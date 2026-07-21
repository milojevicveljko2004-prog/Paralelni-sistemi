//April 2026 final. Zadatak radi!
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>
#include <fstream>

#define N 10
#define BLOCK_SIZE 256
#define p 1.5

__global__ void analize_grades(float* A, float* B, int* C)
{
	__shared__ float shared_A[BLOCK_SIZE + 2]; //+2 granicna elementa, potrebni su za racunanje proseka, moraju da budu u shared_A

	int index = blockDim.x * blockIdx.x + threadIdx.x;
	int local_index = threadIdx.x;

	//Prvo ce u shared_memory da se ucitaju svi odgovarajuci elementi iz A, a posle ce da se nadje nacin za jos dva dodatna
	//iz formule ovo su elementi A[i], a posle treba da se nadju A[i-1] i A[i+1]
	if (index < N)
	{
		shared_A[local_index] = A[index];
	}
	else
	{
		shared_A[local_index] = 0;
	}

	//levi halo
	if (local_index == 0) //prvi element u bloku ce da ucita levi element
	{
		float left_halo;

		if (index - 1 < 0) //ako se prelazi skroz sa leve strane, van granica niza
		{
			left_halo = 0;
		}
		else
		{
			left_halo = A[index - 1];
		}

		shared_A[BLOCK_SIZE] = left_halo;
	}

	//desni halo
	if (local_index == BLOCK_SIZE - 1) //zadnji element iz bloka ce da ucita desni element
	{
		float right_halo;

		if (index + 1 >= N) //ako desni element izlazi van granica niza, onda se uzima da je 0
		{
			right_halo = 0;
		}
		else
		{
			right_halo = A[index + 1];
		}

		shared_A[BLOCK_SIZE + 1] = right_halo;
	}

	__syncthreads();

	//sad kad svaka shared memory ima sve potrebne podatke za racunanje, sad moze da se racuna
	if (index < N)
	{
		if (local_index == 0) //u racunanje ulazi element koji je skroz levo
		{
			B[index] = (shared_A[BLOCK_SIZE] + shared_A[local_index] + shared_A[local_index + 1]) / 3;
		}
		else if (local_index == BLOCK_SIZE - 1) //u racunanje ulazi element koji je skroz desno
		{
			B[index] = (shared_A[local_index - 1] + shared_A[local_index] + shared_A[BLOCK_SIZE + 1]) / 3;
		}
		else //normalno racunanje bez halo elemenata
		{
			B[index] = (shared_A[local_index - 1] + shared_A[local_index] + shared_A[local_index + 1]) / 3;
		}
	}

	//sad racunanje niza C
	if (index < N)
	{
		for (int i = 0; i < N; i++)
		{
			if (fabs(A[i] - B[i]) > p)
				C[i] = 1;
			else
				C[i] = 0;
		}
	}

}

int main()
{
	float A[N] = { 2.0, 3.5, 7.0, 9.5, 10.0, 4.7, 3.4, 9.8, 4.5, 7.7 };
	float B[N];
	int i, C[N];

	float* d_A;
	float* d_B;
	int* d_C;
	 
	//alokacija memorije za GPU
	cudaMalloc((void**)&d_A, N * sizeof(float));
	cudaMalloc((void**)&d_B, N * sizeof(float));
	cudaMalloc((void**)&d_C, N * sizeof(int));

	//slanje podataka GPU - salje se niz A
	cudaMemcpy(d_A, A, N * sizeof(float), cudaMemcpyHostToDevice);

	//poziv kernela i argumenti
	int threads = BLOCK_SIZE;
	int blocks = (N + BLOCK_SIZE - 1) / BLOCK_SIZE;

	analize_grades << <blocks, threads >> > (d_A, d_B, d_C);

	//preuzimanje rezultata od GPU i ispis
	cudaMemcpy(B, d_B, N * sizeof(float), cudaMemcpyDeviceToHost);
	cudaMemcpy(C, d_C, N * sizeof(int), cudaMemcpyDeviceToHost);

	printf("Pocetni niz A:\n");
	for (i = 0; i < N; i++)
	{
		printf("%f ", A[i]);
	}

	printf("\nNiz B:\n");
	for (i = 0; i < N; i++)
	{
		printf("%f ", B[i]);
	}

	printf("\nNiz C:\n");
	for (i = 0; i < N; i++)
	{
		printf("%d ", C[i]);
	}

	//oslobadjanje alocirane memorije
	cudaFree(d_A);
	cudaFree(d_B);
	cudaFree(d_C);

	return 0;
}