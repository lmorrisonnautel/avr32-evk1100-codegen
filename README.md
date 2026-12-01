# EVK1100 FreeRTOS code size

Compares the code generated for one real UC3 program by two published AVR32 toolchain images:

| Image | Compiler |
| --- | --- |
| `ghcr.io/lmorrisonnautel/avr32-gnu-toolchain:3.4.3.820` | GCC 4.4.7, the final Atmel toolchain |
| `ghcr.io/lmorrisonnautel/avr32-gnu-toolchain:gcc-4.9` | GCC 4.9.4 |

The program is the FreeRTOS V8.2.3 EVK1100 demo, `FreeRTOS/Demo/AVR32_UC3/AT32UC3A/GCC`, part `uc3a0512`. That tag is the last numbered FreeRTOS release before the MIT relicensing. Its GCC makefile is the EVK1100 demo the FreeRTOS AVR32 page documents, and the kernel port is in the same tree. The commit is pinned in [`sources.list`](sources.list).

This work is undertaken on a best-effort basis. There is no warranty of suitability for any purpose.

## What is compared

`-O0` is the optimization the demo's own makefile requests. `-O2` and `-Os` are the quality comparison. Both builds keep `-ffunction-sections`, `-fdata-sections`, and the demo's `--gc-sections` link. The makefile's `-march=uc` is passed as `-march=ucr2`, because that is the architecture `-mpart=uc3a0512` already selects and the generic `uc` name now conflicts with it. `compat/uc3-header-names.h` is force-included so the 2007 demo's pin names and INTC priority-field names resolve to the names in header pack 6.2.0.742. `compat/sys` supplies the Newlib helpers `set_cpu_hz` and `usart_init`, which this Newlib does not ship. Both images receive the same aliases and the same empty helpers.

The report has two sizes:

- **Project object `.text`.** The demo, the FreeRTOS kernel, and the UC3 drivers, compiled by each compiler. Newlib and libgcc are not in this sum.
- **Linked image `.text`.** The ELF, which also contains newlib and libgcc from that image. Those libraries were themselves built by the compiler in the image.

A larger function is a candidate to inspect. It is not by itself a failed build. The hand-written port assembly is the same source in both builds.

## Run

The sources are downloaded at build time and are not stored in this repository.

```bash
bash scripts/run.sh
```

The report is `out/report.md`. GitHub Actions runs the same script and uploads `out`.

Scripts in this repository are MIT. FreeRTOS 8.2.3 is the historical GPL distribution with the FreeRTOS exception. The EVK1100 makefile and drivers carry Atmel's license in their own files. None of that source is vendored here.
