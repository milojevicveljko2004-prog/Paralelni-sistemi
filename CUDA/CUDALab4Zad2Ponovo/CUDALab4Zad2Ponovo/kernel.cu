//Lab 4 Zad 2 final. Zadatak radi!
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>

#define N 4
#define TILE_X 16
#define TILE_Y 16

__global__ void create_array(float* A, float* B)
{
	__shared__ float shared_A[TILE_Y][TILE_X];

	//ali pazi - matrica je A[y][x] kod CUDA!
	int col = blockDim.x * blockIdx.x + threadIdx.x;
	int row = blockDim.y * blockIdx.y + threadIdx.y;

	int tx = threadIdx.x;
	int ty = threadIdx.y;

	//prvo deljiva memorija svakog bloka dobija svoje podatke, a posle treba da dobije i dodatne podatke
	if (row < N && col < N)
	{
		shared_A[ty][tx] = A[row * N + col];
	}
	else
	{
		shared_A[ty][tx] = 0;
	}

	__syncthreads();

	//ovi podaci koji su sad u shared_A su podaci koji se dobiju kad se podeli matrica na delove(mora da se nacrta da se vidi)
	//ali svakom bloku treba jos podataka iz drugih blokova.

	if (ty == 0) //samo prvi element svake kolone ce poceti racunanje
	{
		float sum = 0;

		//racuna se parcijalna suma. Recimo BLOCK[0] ima prva dva elementa prve kolone i prva dva elementa druge(zbog podele od malopre)
		//To su parcijalne sume, jer cela kolona možda ima još elemenata ispod.
		for (int i = 0; i < blockDim.x; i++)
		{
			sum += shared_A[i][tx];
		}

		//atomicAdd jer je parcijalna suma
		atomicAdd(&B[col], sum);
	}

}

int main()
{
	float A[N][N], B[N];
	int i, j;
	float* d_A;
	float* d_B;

	//inicijalizacija
	for (i = 0; i < N; i++)
	{
		for (j = 0; j < N; j++)
		{
			A[i][j] = i + j + 1;
		}
	}

	//alokacija memorije na GPU
	cudaMalloc((void**)&d_A, N * N * sizeof(float));
	cudaMalloc((void**)&d_B, N * sizeof(float));

	//slanje podataka GPU - ulazni niz
	cudaMemcpy(d_A, A, N * N * sizeof(float), cudaMemcpyHostToDevice);

	//poziv kernela(GPU da se izvrsi) i argumenti. Da li treba poziv da bude 1D? Ako da, zasto?
	dim3 threads(TILE_X, TILE_Y);
	dim3 blocks(
		(N + TILE_X - 1) / TILE_X,
		(N + TILE_Y - 1) / TILE_Y
	);

	create_array << <blocks, threads >> > (d_A, d_B);

	//primanje rezultata od GPU - izlazni niz
	cudaMemcpy(B, d_B, N * sizeof(float), cudaMemcpyDeviceToHost);

	printf("Pocetna matrica:\n");
	for (i = 0; i < N; i++)
	{
		for (j = 0; j < N; j++)
		{
			printf("%f ", A[i][j]);
		}
		printf("\n");
	}

	printf("\nRezultujuci niz:\n");
	for (i = 0; i < N; i++)
	{
		printf("%f ", B[i]);
	}

	cudaFree(d_A);
	cudaFree(d_B);

	return 0;
}