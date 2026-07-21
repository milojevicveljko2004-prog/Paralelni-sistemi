//Lab4 Zad1 final. Zadatak radi!
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>

#define N 5
#define BLOCK_SIZE 256

__global__ void transform_array(int* A, int* B)
{
	__shared__ int shared_A[BLOCK_SIZE + 2]; //deljiva memorija za A. Svaki blok racuna svoje elemente za B, trebace mu +2 iz A za to racunanje

	int index = blockDim.x * blockIdx.x + threadIdx.x; //jednoznacni identifikator za svaku nit
	int local_index = threadIdx.x; //id niti iz bloka. Ako je BLOCK_SIZE=4 ovo je 0, 1, 2, 3. Znaci vise blokova = vise niti koje mogu da imaju isti local_index

	//1) svaka nit iz bloka ucitava po element iz A koji joj treba(bez 2 dodatna, njih ce posle)
	if (index < N)
	{
		//svaki blok ima svoj shared_A
		//tako ce recimo BLOCK[0] da ima shared_A[A[0], A[1], A[2], A[3]] pa ce BLOCK[1] da ima svoj shared_A[A[4], A[5], A[6], A[7]]
		shared_A[local_index] = A[index];
	}

	//2) svaki blok sad ima BLOCK_SIZE elemenata iz A. Sad mu trebaju jos 2 desna da bih mogao da racuna formulu.
	/*blok 0 ima svoj shared_A :
	[A0, A1, A2, A3, halo, halo]

	blok 1 ima svoj shared_A :
	[A4, A5, A6, A7, halo, halo]*/

	//Prve dve niti u bloku ce da izracunaju ddatna dva desna elementa
	if (local_index < 2) //znaci indeks u bloku 0 ili 1, a ovo rade i jedna i druga nit
	{
		//blockIdx.x odredjuje koji je pocetak bloka(da li se krece od bloka 0 ili 1 ili 2...)
		// + blockDim.x je pomeranje od pocetka bloka pa tacno do kraja gde je indeks prvog element desno od bloka
		//a threadIdx.x ako je 0 uzima prvi desni element, a ako je 1 uzima drugi desni element
		int halo_index = blockDim.x * blockIdx.x + blockDim.x + threadIdx.x;

		if (halo_index < N)
		{
			shared_A[BLOCK_SIZE + threadIdx.x] = A[halo_index];
		}
	}

	__syncthreads();

	//sad moze da se radi racunanje
	if (index < N - 2)
	{
		B[index] = (shared_A[local_index] + shared_A[local_index + 1] + shared_A[local_index + 2]) / 3;
	}
}

int main()
{
	int A[N], B[N - 2], i;
	int* d_A;
	int* d_B;

	//inicijalizacija
	for (i = 0; i < N; i++)
	{
		A[i] = i + 1;
	}

	//alociranje memorije za GPU
	cudaMalloc((void**)&d_A, N * sizeof(int));
	cudaMalloc((void**)&d_B, (N - 2) * sizeof(int));

	//slanje podataka za GPU. Ulazni niz + izlazni(koji ce GPU da vrati)
	cudaMemcpy(d_A, A, N * sizeof(int), cudaMemcpyHostToDevice);
	//cudaMemcpy(d_B, B, (N - 2) * sizeof(int), cudaMemcpyHostToDevice); //ne mora da se salje izlazni niz

	//poziv kernela(GPU da se izvrsi) i argumenti

	int threads = BLOCK_SIZE;
	int blockes = (N - 2 + threads - 1) / threads;

	transform_array << <blockes, threads >> > (d_A, d_B);

	//dobijanje niza od GPU i stampanje
	cudaMemcpy(B, d_B, (N - 2) * sizeof(int), cudaMemcpyDeviceToHost);

	printf("Niz A:\n");
	for (i = 0; i < N; i++)
	{
		printf("%d ", A[i]);
	}

	printf("Rezultujuci niz:\n");
	for (i = 0; i < N - 2; i++)
	{
		printf("%d ", B[i]);
	}

	cudaFree(d_A);
	cudaFree(d_B);

	return 0;
}

//Znaci u shared_A moraju da budu svi elementi koji su potrebni celom BLOKU da bi SVAKA NIT izracunala svoj element za B
//I onda samo racunanje se pise normalno kad su vec svi potrebni podaci shared_A, samo se pazi da ucestvuje tacan broj niti koliko rezultata treba da bude