//Januar 2026 pod B. Zadatak radi!
#include "mpi.h"
#include <stdio.h>

#define n 5

int main(int argc, char* argv[])
{
	int myrank, size, root, i, j, A[n][n], recvColumn[n], el_glavne_dijagonale[n], van_glavne_dijagonale[n*n-n], index, br, group_rank;
	MPI_Comm new_comm;
	MPI_Datatype column_type, resized_column_type;
	MPI_Group glavna_dijagonala, world;

	MPI_Init(&argc, &argv);
	MPI_Comm_rank(MPI_COMM_WORLD, &myrank);
	MPI_Comm_size(MPI_COMM_WORLD, &size);

	root = 0;

	if (size != n * n)
	{
		printf("Broj procesa mora biti jednak ukupnom broju elemenata matrice %d.\n", n * n);
		MPI_Finalize();
		return 1;
	}

	if (myrank == root)
	{
		//prvo inicijalizacija matrice
		for (i = 0; i < n; i++)
		{
			for (j = 0; j < n; j++)
			{
				A[i][j] = i + j + 1;
			}
		}
	}

	//odredjivanje koji su to procesi glavne dijagonale
	index = 0;
	br = 0;
	for (i = 0; i < n; i++)
	{
		for (j = 0; j < n; j++)
		{
			if (i != j)
			{
				//procesi_glavne_dijagonale[index] = br;
				van_glavne_dijagonale[index] = br;
				index++; //index procesa van glavne dijagonale
			}
			br++; //broj procesa
		}
	}

	//treba kreirati komunikator koji ce sadrzati samo procese glavne dijagonale tako sto od svih procesa izbacim one koji su van glavne dijagonale
	MPI_Comm_group(MPI_COMM_WORLD, &world);
	MPI_Group_excl(world, index, van_glavne_dijagonale, &glavna_dijagonala);
	//sad kad imam grupu napravim komunikator
	MPI_Comm_create(MPI_COMM_WORLD, glavna_dijagonala, &new_comm);


	//svaki od procesa iz grupe je primio kolonu matrice i treba da radi racunanje
	if (new_comm != MPI_COMM_NULL)
	{
		MPI_Comm_rank(new_comm, &group_rank);

		//sad svim procesima glavne dijagonale posalji po jednu kolonu matrice
		//a kolonu treba napraviti izvedeni tip

		MPI_Type_vector(n, 1, n, MPI_INT, &column_type);
		MPI_Type_commit(&column_type);

		//prosirenje tipa zbog Scatter
		MPI_Type_create_resized(column_type, 0, sizeof(int), &resized_column_type);
		MPI_Type_commit(&resized_column_type);

		MPI_Scatter(&A[0][0], 1, resized_column_type, recvColumn, n, MPI_INT, 0, new_comm); //root se misli na root u novom komunikatoru, ovde je slucajno isto 0

		float proizvod = 1.0;

		for (i = 0; i < n; i++)
		{
			proizvod *= (float)recvColumn[i];
		}

		printf("Ja sam proces %d u novom komunikatoru. Moj rank u MPI_COMM_WORLD je %d. Proizvod moje kolone je %f.\n", group_rank, myrank, proizvod);
	}

	MPI_Finalize();
	return 0;
}
