#include "mriscv.h"
int main(void) {
    led_set(0xAA);   /* langsung tulis konstanta ke LED, TANPA sw+lw RAM */
    for(;;){}
}
