#ifndef EVK1100_UC3_HEADER_NAMES_H
#define EVK1100_UC3_HEADER_NAMES_H

/* The 2007 EVK1100 demo names multiplexed pins the way the headers of that
   year did. Header pack 6.2.0.742, which both images ship, inserts an
   instance index and drops the repeated PWM token. Force-including this
   file gives the demo those older names. Both compilers see the same
   aliases, so the size comparison stays on the code they emit. */

#include <avr32/io.h>

#ifndef AVR32_PWM_PWM_0_FUNCTION
# define AVR32_PWM_PWM_0_FUNCTION AVR32_PWM_0_FUNCTION
# define AVR32_PWM_PWM_1_FUNCTION AVR32_PWM_1_FUNCTION
# define AVR32_PWM_PWM_2_FUNCTION AVR32_PWM_2_FUNCTION
# define AVR32_PWM_PWM_3_FUNCTION AVR32_PWM_3_FUNCTION
# define AVR32_PWM_PWM_6_PIN AVR32_PWM_6_PIN
# define AVR32_PWM_PWM_6_FUNCTION AVR32_PWM_6_FUNCTION
#endif

#ifndef AVR32_USART0_RXD_0_PIN
# define AVR32_USART0_RXD_0_PIN AVR32_USART0_RXD_0_0_PIN
# define AVR32_USART0_RXD_0_FUNCTION AVR32_USART0_RXD_0_0_FUNCTION
# define AVR32_USART0_TXD_0_PIN AVR32_USART0_TXD_0_0_PIN
# define AVR32_USART0_TXD_0_FUNCTION AVR32_USART0_TXD_0_0_FUNCTION
#endif

#ifndef AVR32_USART1_RXD_0_PIN
# define AVR32_USART1_RXD_0_PIN AVR32_USART1_RXD_0_0_PIN
# define AVR32_USART1_RXD_0_FUNCTION AVR32_USART1_RXD_0_0_FUNCTION
# define AVR32_USART1_TXD_0_PIN AVR32_USART1_TXD_0_0_PIN
# define AVR32_USART1_TXD_0_FUNCTION AVR32_USART1_TXD_0_0_FUNCTION
#endif

#endif
