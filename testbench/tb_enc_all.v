`timescale 1ns/1ns
module tb_enc_all;

    parameter TI = 0;

    tb_encryption_param #(.l(128), .y(128), .TI(TI), .KAT("LWC_AEAD_KAT_128_128.txt")) u_default();
    tb_encryption_param #(.l(0),   .y(128), .TI(TI), .KAT("LWC_AEAD_KAT_0_128.txt"))   u_l0();
    tb_encryption_param #(.l(128), .y(0),   .TI(TI), .KAT("LWC_AEAD_KAT_128_0.txt"))   u_y0();
    tb_encryption_param #(.l(0),   .y(0),   .TI(TI), .KAT("LWC_AEAD_KAT_0_0.txt"))     u_l0y0();

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("test.vcd");
            $dumpvars;
        end
        wait (u_default.done && u_l0.done && u_y0.done && u_l0y0.done);
        $display(" default: %0s", u_default.n_fail == 0 ? "PASS" : "FAIL");
        $display(" l0     : %0s", u_l0.n_fail      == 0 ? "PASS" : "FAIL");
        $display(" y0     : %0s", u_y0.n_fail      == 0 ? "PASS" : "FAIL");
        $display(" l0y0   : %0s", u_l0y0.n_fail    == 0 ? "PASS" : "FAIL");
        $finish;
    end
endmodule
