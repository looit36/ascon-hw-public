# ASCON Testbench Guide

## Requirements
  - Cadence Xcelium installed
  - Cadence vManager installed

Check that the tool is available:
```
xrun -version
vmanager -version
```

## Prepare the testbench

Ensure that `testbench/aead_parameters.v` exists and contains the required
parameters and test inputs.

From the repository root, enter the testbench directory:

```bash
cd testbench
```

## Select the implementation
| Run | Testbench top | TI | Source list |
| :---:   | :---: | :---: | :---: |
| Encryption | tb_encryption | 0 | program_files_enc.txt |
| Encryption | tb_encryption | 1 | program_files_enc.txt |
| Decryption | tb_decryption | 0 | program_files_dec.txt |
| Decryption | tb_decryption | 1 | program_files_dec.txt |

Fault protection is disabled by default

## 1. Encryption
```
xrun -64bit -timescale 1ns/1ns -sv -f program_files_enc_all.txt -top tb_enc_all \
     -access +rwc -l encryption_all.log -coverage all -covoverwrite -covworkdir cov_all
```

## 2. Encryption with Threshold implementation
```
xrun -64bit -timescale 1ns/1ns -sv -f program_files_enc_all.txt -top tb_enc_all -defparam tb_enc_all.TI=1 \
     -access +rwc -l encryption_ti.log -coverage all -covoverwrite -covworkdir cov_all_ti
```
