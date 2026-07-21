//Komunikacija izmedju servera i klijenta bez deadlock-a
//Zadatak radi!
#include "mpi.h"
#include <iostream>
#include <stdio.h>
#define m 5 //svaki proces ce imati lokalni niz od 5 elemenata

int main(int argc, char* argv[])
{
	int myrank, size, sum, i;
	MPI_Status status;

	MPI_Init(&argc, &argv);
	MPI_Comm_rank(MPI_COMM_WORLD, &myrank);
	MPI_Comm_size(MPI_COMM_WORLD, &size);

	int* a = (int*)malloc(m * sizeof(int));

	//inicijalizacija lokalnih nizova svih procesa
	for (i = 0; i < m; i++)
	{
		a[i] = myrank + i + 1;
	}

	int data = 0; //ovo je taj podatak ciji ce bitovi da se menjaju

	//svaki proces nalazi sumu za svoj niz
	sum = 0;
	for (i = 0; i < m; i++)
	{
		sum += a[i];
	}

	// Ako proces nije poslednji, prvo prima broj od sledeceg procesa
	if (myrank != size - 1)
	{
		//i ovo ce biti blokirajuce sve dok ne primi. Znaci i omogucava da se poslednji proces da krene prvi.
		MPI_Recv(&a, 1, MPI_INT, myrank + 1, 0, MPI_COMM_WORLD, &status);
	}

	// Ako je suma parna, postavlja svoj bit na poziciji myrank
	if (sum % 2 == 0)
	{
		data = data | (1 << myrank);
	}

	if (myrank != 0) //svi osim prvog procesa salju podatak
	{
		MPI_Send(&data, 1, MPI_INT, myrank - 1, 0, MPI_COMM_WORLD);
	}
	else //nulti proces cita bitove i ispisuje identifikatore procesa
	{
		printf("Procesi sa parnom sumom elemenata su:\n");
		for (i = 0; i < size; i++)
		{
			if (data & (1 << i))
			{
				printf("P%d ", i);
			}
		}
		printf("\n");
	}

	// Opcioni ispis radi provere
	printf("Proces %d: suma = %d\n", myrank, sum);

	free(a);
	MPI_Finalize();
	return 0;
}
