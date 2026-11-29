#ifndef __SOFTFP__
#error "__SOFTFP__ not defined"
#elif __SOFTFP__ != 1
#error "__SOFTFP__ is not 1"
#endif

#ifndef __ARM_PCS
#error "__ARM_PCS not defined"
#elif __ARM_PCS != 1
#error "__ARM_PCS is not 1"
#endif

#ifdef __ARM_PCS_VFP
#error "__ARM_PCS_VFP should not be defined for soft-float"
#endif

int ok;

/** manifest:
syntax
args = --target=arm-linux-gnueabi -mcpu=cortex_m0
*/
