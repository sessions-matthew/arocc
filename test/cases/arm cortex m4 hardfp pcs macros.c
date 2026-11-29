#ifdef __SOFTFP__
#error "__SOFTFP__ should not be defined for Cortex-M4F eabihf"
#endif

#ifndef __ARM_PCS
#error "__ARM_PCS not defined"
#elif __ARM_PCS != 1
#error "__ARM_PCS is not 1"
#endif

#ifndef __ARM_PCS_VFP
#error "__ARM_PCS_VFP not defined"
#elif __ARM_PCS_VFP != 1
#error "__ARM_PCS_VFP is not 1"
#endif

int ok;

/** manifest:
syntax
args = --target=thumb-freestanding-eabihf -mcpu=cortex_m4
*/
