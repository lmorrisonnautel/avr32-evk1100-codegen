#ifndef EVK1100_SYS_CPU_H
#define EVK1100_SYS_CPU_H

/* The published images' Newlib does not provide the Atmel helpers
   set_cpu_hz, set_usart_base, and usart_init. The EVK1100 port calls
   them from _init_startup. Empty definitions let that file compile and
   link. Both compilers see the same bodies. */

static inline void set_cpu_hz(unsigned long hz)
{
  (void)hz;
}

#endif
