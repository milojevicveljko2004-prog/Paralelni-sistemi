//Oktobar 2025. Zadatak radi!
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>
#include <fstream>
#include <string.h>

#define n 15
#define m 3
#define BLOCK_SIZE 256

__global__ void find_sequences(char* A, char* subseq, int* B)
{
	//svaki blok treba da ucestvuje u pronalazenju sekvence
	//svaki blok ima svojih BLOCK_SIZE karaktera iz cele sekvence
	//Ali sekvenca moze da pocne od kraja njegovog dela, pa da se nastavi u drugom bloku
	//To znaci da bi proverio da li je sekvenca, trebaju mu i ti podaci iz narednog bloka
	//U najgorem slucaju je samo jedan karakter u njegovom bloku, a preostalih duzina_sekvence-1 su u drugom
	//bas zato deljiva memorija treba da ima BLOCK_SIZE(svi elementi bloka) + preostali potrebni iz narednog
	//__shared__ char shared_A[BLOCK_SIZE + m - 1]; Ipak radim drugi nacin...

	//Druga ideja(ChatGPT): Svaka nit izracuna da li sekvenca pocinje bas od njenog indeksa

	int index = blockDim.x * blockIdx.x + threadIdx.x;
	//int local_index = threadIdx.x;

	if (index >= n)
		return;

	//ako nema mesta za podsekvencu i te niti ne ucestvuju u pronalazenju
	if (index + m > n)
		return;

	int found = 1;

	//svaka nit krece od svog elementa do koliko ima elementa u sekvenci i poredi elemente iz A sa sekvencom
	//ako se bar jednom desi razlika, ta nit nista ne treba da upise jer nema sekvence
	for (int i = 0; i < m; i++)
	{
		if (A[index + i] != subseq[i])
		{
			found = 0;
			break;
		}
	}

	if (found == 1) //jeste sekvenca
	{
		B[index] = 1;
	}
}

int main()
{
	char A[n] = { 'A', 'U', 'C', 'G', 'G', 'A', 'C', 'G', 'U', 'A', 'A', 'C', 'G', 'U', 'U' };
	char subseq[m] = { 'C', 'G', 'U' };
	int B[n]; //na pocetku svake pronadjene podsekvence ce biti 1, na ostalim 0

	//inicijalizovacu B na 0, pa ce GPU samo da postavi jedinice gde treba
	for (int i = 0; i < n; i++)
	{
		B[i] = 0;
	}

	char* d_A;
	char* d_subseq;
	int* d_B;

	//alociranje GPU memorije
	cudaMalloc((void**)&d_A, n * sizeof(char));
	cudaMalloc((void**)&d_subseq, m * sizeof(char));
	cudaMalloc((void**)&d_B, n * sizeof(int));

	//prosledjivanje podataka za GPU - niz A, B i subseq
	cudaMemcpy(d_A, A, n * sizeof(char), cudaMemcpyHostToDevice);
	cudaMemcpy(d_B, B, n * sizeof(int), cudaMemcpyHostToDevice);
	cudaMemcpy(d_subseq, subseq, m * sizeof(char), cudaMemcpyHostToDevice);

	//poziv kernela i argumenti

	int threads = BLOCK_SIZE;
	int blocks = (n + BLOCK_SIZE - 1) / BLOCK_SIZE;

	find_sequences << <blocks, threads >> > (d_A, d_subseq, d_B);

	//dobijanje rezultata od GPU - niz B
	cudaMemcpy(B, d_B, n * sizeof(int), cudaMemcpyDeviceToHost);

	printf("Pocetni niz A:\n");
	for (int i = 0; i < n; i++)
	{
		printf("%c ", A[i]);
	}

	printf("\nRezultujuci niz B:\n");
	for (int i = 0; i < n; i++)
	{
		printf("%d ", B[i]);
	}

	//oslobadjanje GPU alocirane memorije
	cudaFree(d_A);
	cudaFree(d_subseq);
	cudaFree(d_B);

	return 0;
}

//MOJA IDEJA KOJU SAM ZAPOCEO:
//prvo svaki blok dobija svoje elemente. Ovo je bez dodatnih koji su potrebni.(prvih BLOCK_SIZE)
//if (index < n)
//{
//	shared_A[local_index] = A[index];
//}
//
//if (local_index == BLOCK_SIZE - 1) //zadnji element iz bloka ce da sakupi ostale potrebne elemente
//{
//	int br = 1;
//	for (int i = index; i < index + m - 1; i++)
//	{
//		shared_A[local_index + br] = A[index + br];
//		br++;
//	}
//}
//
//__syncthreads();
//
////sad tek moze da se traze sekvence. Svaki blok trazi u svom shared_A
//for (int i = 0; i < BLOCK_SIZE + m - 1; i++)
//{
//	int j = 0;
//	while (j < m && shared_A[i + j] == subseq[i + j])
//	{
//		j++;
//		if (j == m) //nadjena sekvenca
//		{
//			B[index] = 1;
//			i += j;
//		}
//	}
//}