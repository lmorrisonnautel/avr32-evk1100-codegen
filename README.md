# EVK1100 FreeRTOS code size

Compares the code generated for one real UC3 program by two published AVR32 toolchain images:

| Image | Compiler |
| --- | --- |
| `ghcr.io/lmorrisonnautel/avr32-gnu-toolchain:3.4.3.820` | GCC 4.4.7, the final Atmel toolchain |
| `ghcr.io/lmorrisonnautel/avr32-gnu-toolchain:gcc-4.9` | GCC 4.9.4 |

The program is the EVK1100 GCC example in ASF 3.43.0, `thirdparty/freertos/demo/avr32_uc3_example/at32uc3a0512_evk1100/gcc`, part `uc3a0512`. That example is wired to FreeRTOS 7.0.0 and `ARCH=ucr2`, and it compiles ASF's own UC3 drivers. The commit is pinned in [`sources.list`](sources.list). ASF 3.43.0 also vendors FreeRTOS 7.3.0 through 10.0.0, and those trees contain Cortex-M ports only.

This work is undertaken on a best-effort basis. There is no warranty of suitability for any purpose.

## What is compared

`-Os` is the optimization the example's own makefile requests. `-O0` and `-O2` are built as well. Both builds keep the makefile's `-ffunction-sections`, `-fdata-sections`, `-mrelax`, and `--gc-sections` link. The makefile's `-mno-cond-exec-before-reload` is removed for both images, because GCC 4.9.4 does not define that GCC 4.4 option.

A third batch builds the same three levels with the GCC 4.9.4 image and adds `-flto` to the C, C++, and link lines. GCC 4.4.7 has no `-flto`. That batch currently stops while writing LTO bytecode: this backend's machine-specific builtins have no `TARGET_BUILTIN_DECL` hook, which is what the bytecode stream needs. The report records that diagnostic, and the other two builds still finish.

The report has two sizes:

- **Project object `.text`.** The example, the FreeRTOS kernel, and the UC3 drivers, compiled by each compiler. Newlib and libgcc are not in this sum.
- **Linked image `.text`.** The ELF, which also contains newlib and libgcc from that image. Those libraries were themselves built by the compiler in the image.

A larger function is a candidate to inspect. It is not by itself a failed build. The hand-written port assembly is the same source in both builds.

## Run

The sources are downloaded at build time and are not stored in this repository.

```bash
bash scripts/run.sh
```

The report is `out/report.md`. GitHub Actions runs the same script and uploads `out`. Each build also writes `relax.txt`: the assembler and linker lines, each object's ELF flags, and its relocation-type counts. `dis/main.o.rel.dis` and `dis/usart.o.rel.dis` are those objects with relocations still attached.

## Stretch goal

The UC3 GCC port in ASF 3.43.0 is the last AVR32 FreeRTOS port that framework shipped, and it targets FreeRTOS 7.0.0. A later project is to carry `portable/gcc/avr32_uc3`, and the ASF UC3 drivers that port calls, onto an upstream FreeRTOS 11 or newer kernel.

Scripts in this repository are MIT. FreeRTOS 7.0.0 is the historical GPL distribution with the FreeRTOS exception. ASF 3.43.0 carries Microchip's license in its own files, including the term that it is used with a Microchip microcontroller. None of that source is vendored here.
