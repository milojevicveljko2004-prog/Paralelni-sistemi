//Oktobar 2 2025. Zadatak radi.
//Broj vrsta = broj saksija/biljaka
//Broj kolona = merenja vlaznosti na svakih sat vremena
//Biljke koje trebam da vratim su zapravo broj vrste te biljke(prva biljka=0. druga=1, itd...)
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>

#define M 8
#define N 4
#define BLOCK_SIZE 256

__global__ void detect_plants(float* A, int* B, int* C)
{
	int index = blockDim.x * blockIdx.x + threadIdx.x;

	if (index >= N) //svaka nit obradjuje svoju biljku(svoj red)
		return;

	int period = 0;

	// gledamo od poslednjeg merenja unazad
	for (int i = M - 1; i > 0; i--)
	{
		//biljka nije zalivena. Ali smestamo je u niz, samo ako nije zalivena 5 sati, znaci 5 puta za redom da ovo vazi.
		if (A[index * M + i] < 0.5 && A[index * M + i] < A[index * M + i - 1])
		{
			period++;
		}
		else
		{
			break;
		}
	}

	//if (period >= 5) //ako biljka nije zalivena 5 sati
	//{
	//	int pos = atomicAdd(zaZalivanje, 1); //sve niti pisu u B i C. Mora da se spreci istovremeni upis. 

	//	B[pos] = index;   // broj biljke
	//	C[pos] = period;  // koliko sati nije dobro zalivena
	//}

	// B[index] cuva koliko sati je proslo od prethodnog uspesnog zalivanja. I onda mi ni ne treba niz C
	B[index] = period;
}

int main()
{
	//inicijalizacija
	float A[N][M] = {
		{0.9, 0.8, 0.7, 0.6, 0.4, 0.3, 0.2, 0.1}, // ne treba
		{0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2}, // nije 5 sati
		{0.9, 0.8, 0.7, 0.6, 0.7, 0.8, 0.9, 1.0}, // ne treba
		{0.9, 0.7, 0.4, 0.3, 0.2, 0.1, 0.09, 0.08} // treba zaliti
	};
	int B[N];
	int C[N]; //da bi se dobio i period uspesnog zalivanja
	int i, j;

	float* d_A;
	int* d_B;
	int* d_C;
	//int* d_zaZalivanje;

	//alociranje memorije za GPU
	cudaMalloc((void**)&d_A, N * M * sizeof(float));
	cudaMalloc((void**)&d_B, N * sizeof(int));
	cudaMalloc((void**)&d_C, N * sizeof(int));
	//cudaMalloc((void**)&d_zaZalivanje, sizeof(int));

	//slanje podataka za GPU - ulazna matrica
	cudaMemcpy(d_A, A, N * M * sizeof(float), cudaMemcpyHostToDevice);
	//cudaMemcpy(d_zaZalivanje, &zaZalivanje, sizeof(int), cudaMemcpyHostToDevice);

	//poziv kernela i argumenti - za 1D niz jer je takav raspored rada niti
	//svaka nit obradjuje svoju vrstu.
	
	int threads = BLOCK_SIZE;
	int blocks = (N + BLOCK_SIZE - 1) / BLOCK_SIZE;

	detect_plants << <blocks, threads >> > (d_A, d_B, d_C);

	//preuzimanje rezultata od GPU - izlazni nizovi
	cudaMemcpy(B, d_B, N * sizeof(int), cudaMemcpyDeviceToHost);
	cudaMemcpy(C, d_C, N * sizeof(int), cudaMemcpyDeviceToHost);
	//cudaMemcpy(&zaZalivanje, d_zaZalivanje, sizeof(int), cudaMemcpyDeviceToHost);

	//stampanje rezultata

	printf("Pocetna matrica A:\n");
	for (i = 0; i < N; i++)
	{
		for (j = 0; j < M; j++)
		{
			printf("%.2f ", A[i][j]);
		}
		printf("\n");
	}

	//Prikaz biljaka koje trebaju da budu zalivene
	/*for (i = 0; i < N; i++)
	{
		printf("Biljka: %d. Vreme od zadnjeg zalivanja: %d sata.\n", B[i], C[i]);
	}*/

	printf("\nRezultat:\n");
	for (i = 0; i < N; i++)
	{
		printf("Biljka %d: period = %d sati", i, B[i]);

		if (B[i] >= 5)
		{
			printf(" -> treba zaliti");
		}

		printf("\n");
	}

	//oslobadjanje GPU memorije
	cudaFree(d_A);
	cudaFree(d_B);
	cudaFree(d_C);

	return 0;
}