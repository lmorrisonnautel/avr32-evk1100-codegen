#ifndef EVK1100_UC3_HEADER_NAMES_H
#define EVK1100_UC3_HEADER_NAMES_H

/* The 2007 EVK1100 demo names multiplexed pins and the INTC priority field
   the way the headers of that year did. Header pack 6.2.0.742, which both
   images ship, uses a later spelling. These aliases are the same for both
   compilers, so the size comparison stays on the code they emit.

   The priority-field values are also used from exception.S, so they are
   plain constants. Header 6.2 places INTLEVEL at bits 31:30. */

#ifndef AVR32_INTC_IPR0_INTLEV_SIZE
# define AVR32_INTC_IPR0_INTLEV_SIZE 2
# define AVR32_INTC_IPR0_INTLEV_MASK 0xc0000000
# define AVR32_INTC_IPR0_INTLEV_OFFSET 30
#endif

#ifndef __ASSEMBLER__
# include <avr32/io.h>

# ifndef AVR32_PWM_PWM_0_FUNCTION
#  define AVR32_PWM_PWM_0_FUNCTION AVR32_PWM_0_FUNCTION
#  define AVR32_PWM_PWM_1_FUNCTION AVR32_PWM_1_FUNCTION
#  define AVR32_PWM_PWM_2_FUNCTION AVR32_PWM_2_FUNCTION
#  define AVR32_PWM_PWM_3_FUNCTION AVR32_PWM_3_FUNCTION
#  define AVR32_PWM_PWM_6_PIN AVR32_PWM_6_PIN
#  define AVR32_PWM_PWM_6_FUNCTION AVR32_PWM_6_FUNCTION
# endif

# ifndef AVR32_USART0_RXD_0_PIN
#  define AVR32_USART0_RXD_0_PIN AVR32_USART0_RXD_0_0_PIN
#  define AVR32_USART0_RXD_0_FUNCTION AVR32_USART0_RXD_0_0_FUNCTION
#  define AVR32_USART0_TXD_0_PIN AVR32_USART0_TXD_0_0_PIN
#  define AVR32_USART0_TXD_0_FUNCTION AVR32_USART0_TXD_0_0_FUNCTION
# endif

# ifndef AVR32_USART1_RXD_0_PIN
#  define AVR32_USART1_RXD_0_PIN AVR32_USART1_RXD_0_0_PIN
#  define AVR32_USART1_RXD_0_FUNCTION AVR32_USART1_RXD_0_0_FUNCTION
#  define AVR32_USART1_TXD_0_PIN AVR32_USART1_TXD_0_0_PIN
#  define AVR32_USART1_TXD_0_FUNCTION AVR32_USART1_TXD_0_0_FUNCTION
# endif

/* ICR3 is the first entry of the cause-register array. */
# define icr3 icr[0]
#endif

#endif
