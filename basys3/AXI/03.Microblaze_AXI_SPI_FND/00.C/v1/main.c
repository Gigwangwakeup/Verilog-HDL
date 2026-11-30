/*
 * main.c
 *
 *  Created on: 2026. 11. 29.
 *      Author: kccistc
 */

#include "sleep.h"
#include "stdint.h"

#define SPI_BASE_ADDR 0x44a00000
#define SPI_SR_ADDR (*(volatile uint32_t*)(SPI_BASE_ADDR + 0x00))		// Status Register
#define SPI_TDR_ADDR (*(volatile uint32_t*)(SPI_BASE_ADDR + 0x04))		// Transmit Data Register
#define SPI_BRR_ADDR (*(volatile uint32_t*)(SPI_BASE_ADDR + 0x0c))		// Baud Rate Register

void fnd_write (uint8_t value){
	if ((SPI_SR_ADDR & 1) == 0){
		SPI_TDR_ADDR = value;
	}
}


int main(void)
{
	SPI_BRR_ADDR = 49;
	while(1)
	{
		fnd_write(255);
		sleep(1);
	}

	return 0;
}
