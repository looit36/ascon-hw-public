`timescale 1ns/1ns
module tb_encryption_param #(
    parameter k   = 128,            // Key size
    parameter r   = 64,             // Rate
    parameter a   = 12,             // Initialization round no.
    parameter b   = 6,              // Intermediate round no.
    parameter l   = 128,            // Length of associated data
    parameter y   = 128,            // Length of Plain Text
    parameter TI  = 0,
    parameter FP  = 0,
    parameter KAT = "LWC_AEAD_KAT_128_128.txt"
);

    parameter PERIOD = 20;          // Half clock period
    parameter max = (k>=y && k>=l)? k: ((y>=l)? y: l);

    reg       done = 0;             // set when all KAT vectors are finished
    integer   n_fail = 0;

    reg       clk = 0;
    reg       rst;
    reg [2:0] keyxSI;
    reg [2:0] noncexSI;
    reg [2:0] associated_dataxSI;
    reg [2:0] plain_textxSI;
    reg       encryption_startxSI;
    reg [6:0] r_64xSI;
    reg       r_128xSI;
    reg       r_ptxSI;
    reg [(y > 0? y-1 : 0):0] cipher_text;
    reg [127:0] tag;

    wire  cipher_textxSO;
    wire  tagxSO;
    wire  encryption_readyxSO;

    integer kat_fd, kat_id, kat_total;
    reg [127:0] kat_key, kat_nonce;
    reg [(l > 0? l-1 : 0):0] kat_ad;
    reg [(y > 0? y-1 : 0):0] kat_pt;
    reg [(y > 0? y+127: 127):0] kat_result;
    string line;
    string field, val_str;
    integer n_tok, dummy_rc;

    Ascon #(
        k, r, a, b, l, y, TI, FP
    ) uut (
        clk,
        rst,
        keyxSI,
        noncexSI,
        associated_dataxSI,
        plain_textxSI,
        encryption_startxSI,
        r_64xSI,
        r_128xSI,
        r_ptxSI,
        cipher_textxSO,
        tagxSO,
        encryption_readyxSO
    );

    always #(PERIOD) clk = ~clk;

    task write;
    input [max-1:0] rd, i, key, nonce, ass_data, pt;
    begin
        @(posedge clk);
        {r_128xSI, r_ptxSI, r_64xSI, keyxSI[2:1], associated_dataxSI[2:1], plain_textxSI[2:1], noncexSI[2:1]} = rd;
        keyxSI[0] = key[k-1-i];
        noncexSI[0] = nonce[127-i];
        plain_textxSI[0] = pt[y-1-i];
        associated_dataxSI[0] = ass_data[l-1-i];
    end
    endtask

    task read;
    input integer i;
    begin
        @(posedge clk);
        cipher_text[i] = cipher_textxSO;
        tag[i] = tagxSO;
    end
    endtask

    initial begin
        $display("[%m] Start! l=%0d y=%0d KAT=%0s", l, y, KAT);

        kat_total = 0;
        kat_fd = $fopen(KAT, "r");
        if (kat_fd == 0) begin
            $display("[%m] ERROR: cannot read file %0s", KAT);
            $finish;
        end

        while (!$feof(kat_fd)) begin
            line = "";
            if ($fgets(line, kat_fd)) begin
                field = "";
                val_str = "";
                n_tok = $sscanf(line, "%s = %s", field, val_str);
                if (n_tok >= 1) begin
                    case(field)
                        "Count": begin
                            kat_key = 0;
                            kat_nonce = 0;
                            kat_ad = 0;
                            kat_pt = 0;
                            kat_result = 0;
                            if (n_tok == 2) dummy_rc = $sscanf(val_str, "%d", kat_id);
                        end
                        "Key":   if (n_tok == 2) dummy_rc = $sscanf(val_str, "%h", kat_key);
                        "Nonce": if (n_tok == 2) dummy_rc = $sscanf(val_str, "%h", kat_nonce);
                        "PT":    if (n_tok == 2) dummy_rc = $sscanf(val_str, "%h", kat_pt);
                        "AD":    if (n_tok == 2) dummy_rc = $sscanf(val_str, "%h", kat_ad);
                        "CT": if (n_tok == 2) begin
                            dummy_rc = $sscanf(val_str, "%h", kat_result);
                            run_case(
                                kat_id,
                                kat_key,
                                kat_nonce,
                                kat_ad,
                                kat_pt,
                                kat_result >> 128,
                                kat_result[127:0]
                            );
                            kat_total = kat_total + 1;
                        end
                    endcase
                end
            end
        end
        $fclose(kat_fd);

        if (n_fail == 0)
            $display("[%m] ALL %0d TEST PASS", kat_total);
        else
            $display("[%m] %0d/%0d TEST FAIL", n_fail, kat_total);
        done = 1;                   // tb_enc_all calls $finish when all are done
    end

    task run_case;
        input integer id;
        input [127:0] key, nonce;
        input [(l>0 ? l-1 : 0):0] ad;
        input [(y>0 ? y-1 : 0):0] pt;
        input [(y>0 ? y-1 : 0):0] expected_ct;
        input [127:0] expected_tag;
        integer n;

        begin
            rst = 1;
            encryption_startxSI = 0;
            cipher_text = 0;
            tag = 0;

            repeat (3) @(posedge clk);
            #1;
            rst = 0;

            for (n = 0; n < 128; n = n + 1)
                write($random, n, key, nonce, ad, pt);

            wait (uut.ready === 1'b1)
            @(negedge clk);
                encryption_startxSI = 1;
            @(negedge clk);
                encryption_startxSI = 0;
            wait (encryption_readyxSO === 1'b1);
            @(posedge clk);

            for (n = 0; n < 128; n = n + 1)
                read(n);

            if ((y > 0 && cipher_text !== expected_ct) || tag !== expected_tag) begin
                $display("[%m] TC%0d FAIL | l = %0d y = %0d | tag=%h | exp_tag=%h", id, l, y, tag, expected_tag);
                n_fail = n_fail + 1;
            end
            else begin
                @(negedge clk);
                encryption_startxSI = 1;

                @(negedge clk);
                encryption_startxSI = 0;
                $display("[%m] TC%0d PASS", id);
            end
        end
    endtask
endmodule
