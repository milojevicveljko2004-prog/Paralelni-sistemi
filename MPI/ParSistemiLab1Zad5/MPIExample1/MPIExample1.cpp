//Lab1 Zad 5
//Zadatak radi!
#include "mpi.h"
#include <iostream>
using namespace std;
#define N 10 //recimo da svaki niz ima 10 elemenata

int main(int argc, char* argv[])
{
	int myrank, size, i, sum;
	MPI_Status status;
	int root = 0;
	int tag = 0;

	MPI_Init(&argc, &argv);
	MPI_Comm_rank(MPI_COMM_WORLD, &myrank);
	MPI_Comm_size(MPI_COMM_WORLD, &size);

	int* buffer = (int*)malloc(N * sizeof(int));

	//pronalazi rank procesa cija je suma u baferu deljiva sa rank-om. Svoj myrank salje root-u.
	if (myrank != root)
	{
		//prvo svaki proces radi inicijalizaciju
		for (i = 0; i < N; i++)
		{
			buffer[i] = i + myrank + 1;
		}

		//sad nadji sumu
		sum = 0;
		for (i = 0; i < N; i++)
		{
			sum += buffer[i];
		}

		int msg;
		if (sum % myrank == 0) //zadovoljen uslov
			msg = myrank;
		else
			msg = -1; //ako nije deljiv prosledi -1. Ovo resava problem sa deadlock. MPI_Recv ce ocekivati tacno size vrednosti.

		MPI_Send(&msg, 1, MPI_INT, root, tag, MPI_COMM_WORLD);
	}
	else //root proces
	{
		int p;
		printf("Rangovi procesa koji zadovoljavaju uslov: \n");
		fflush(stdout);
		for (i = 1; i < size; i++) //ocekuje tacno size vrednosti!
		{
			MPI_Recv(&p, 1, MPI_INT, i, tag, MPI_COMM_WORLD, &status);

			if (p != -1) //poslati podatak ispunjava uslov. Ispisi ga:
			{
				printf("%d, ", p);
				fflush(stdout);
			}

		}
	}

	MPI_Finalize();
	return 0;
}
