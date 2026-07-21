//Januar 2026. Zadatak radi!
#include "cuda_runtime.h"
#include "device_launch_parameters.h"
#include <stdio.h>
#include <fstream>
#include <string.h>

#define PASS_SIZE 32 //svaka lozinka u bazi procurelih lozinka je max 32 karaktera. Max velicina lozinke.
#define BLOCK_SIZE 256

__global__ void checkPasswords(char* Password, char* B, int passwordLen, int numOfPasswords, int* found)
{
	int index = blockDim.x * blockIdx.x + threadIdx.x;

	if (index >= numOfPasswords)
		return;

	//svaka nit ima svoju lozinku za proveravanje
	char* myPassword = &B[index * PASS_SIZE];

	int same = 1;
	for (int i = 0; i < passwordLen; i++)
	{
		if (Password[i] != myPassword[i])
		{
			same = 0;
			break;
		}
	}

	//ako je same==1 neka nit je nasla lozinku.
	//ali jos uvek nije sigurno jer ana2024 i ana202444 bi bile ista lozinka. Mora dalje da se proveri
	if (same == 1 && passwordLen < PASS_SIZE)
	{ //ako je lozinka kraca od 32 karaktera, a nadjeni deo se ne zavrsava sa \0 znaci da lozinka ima jos karaktera i nije ista kao h_Password
		if (myPassword[passwordLen] != '\0')
		{
			same = 0;
		}
	}

	if (same == 1) //sad je tek potvrdjeno da je lozinka ista
	{
		atomicExch(found, 1); //bezbedan upis
	}
}

int main()
{
	int n = 4; //recimo da imamo 4 lozinke u bazi procurelih lozinki

	char h_Password[] = "Marko123";
	int h_len = strlen(h_Password);

	if (h_len > PASS_SIZE) //ako je lozinka duza od 32 karaktera, sigurno nije u bazi, jer su u bazi sve lozinke max 32 karaktera
	{
		printf("Vasa lozinka nije u bazi procurelih lozinki.\n");
		return 0;
	}

	char h_B[4 * PASS_SIZE] = { 0 };

	strcpy(&h_B[0 * PASS_SIZE], "MyPassword345");
	strcpy(&h_B[1 * PASS_SIZE], "pera123");
	strcpy(&h_B[2 * PASS_SIZE], "Marko123");
	strcpy(&h_B[3 * PASS_SIZE], "ana2024");

	char* d_Password;
	char* d_B;

	int found = 0;
	int* d_found;

	//alokacija memorije na GPU
	cudaMalloc((void**)&d_Password, (h_len + 1) * sizeof(char));
	cudaMalloc((void**)&d_B, PASS_SIZE * n * sizeof(char));
	cudaMalloc((void**)&d_found, sizeof(int));

	//slanje podataka za GPU
	cudaMemcpy(d_Password, h_Password, (h_len+1)*sizeof(char), cudaMemcpyHostToDevice);
	cudaMemcpy(d_B, h_B, n * PASS_SIZE * sizeof(char), cudaMemcpyHostToDevice);
	cudaMemcpy(d_found, &found, sizeof(int), cudaMemcpyHostToDevice);

	//poziv kernela(GPU na izvrsenje) i argumenti

	int threads = BLOCK_SIZE;
	int blocks = (n + BLOCK_SIZE - 1) / BLOCK_SIZE;

	checkPasswords << <blocks, threads >> > (d_Password, d_B, h_len, n, d_found);

	//preuzmi found od GPU
	cudaMemcpy(&found, d_found, sizeof(int), cudaMemcpyDeviceToHost);

	if (found == 1)
	{
		printf("UPOZORENJE: Vasa lozinka se nalazi u bazi procurelih lozinki!\n");
	}
	else
	{
		printf("Vasa lozinka nije pronadjena u bazi.\n");
	}

	//oslobadjanje alocirane GPU memorije
	cudaFree(d_Password);
	cudaFree(d_B);
	cudaFree(d_found);

	return 0;
}