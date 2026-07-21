//Januar 2026 pod A. Zadatak radi!
#include "mpi.h"
#include <stdio.h>

#define n 3
#define s 5
#define k 6

int main(int argc, char* argv[])
{
	int myrank, size, i, j, A[n][s], B[s][k], C[n][k], local_c[n][k], root, process_parts, recv_columns[s*k];
	MPI_Datatype column_type, resized_column_type, cyclic_column_type, scatter;

	MPI_Init(&argc, &argv);
	MPI_Comm_rank(MPI_COMM_WORLD, &myrank);
	MPI_Comm_size(MPI_COMM_WORLD, &size);

	if (k % size != 0)
	{
		printf("Broj kolona matrice B %d mora biti deljiv sa brojem procesa.\n", k);
		MPI_Finalize();
		return 1;
	}

	root = 0;

	if (myrank == root)
	{
		//inicijalizacija matrica
		for (i = 0; i < n; i++)
		{
			for (j = 0; j < s; j++)
			{
				A[i][j] = i + j + 1;
			}
		}

		for (i = 0; i < s; i++)
		{
			for (j = 0; j < k; j++)
			{
				B[i][j] = i * j + i + j + 1;
			}
		}
	}

	//root salje svakom procesu celu matricu A
	MPI_Bcast(&A[0][0], n * s, MPI_INT, root, MPI_COMM_WORLD);

	//kolone matrice se salju svakom procesu. Treba nam izvedeni tip za kolonu matrice
	MPI_Type_vector(s, 1, k, MPI_INT, &column_type); //broj vrsta puta pristupama, svaki put uzimamo po jedan element, razmak je broj elemenata u vrsti = broj kolona
	MPI_Type_commit(&column_type);

	//svaki proces treba da dobije kolone sa indeksima i, i+size, itd...
	//prvo trebamo da "naredimo" da tip posmatra kolone sa razmakom sizeof(int)
	MPI_Type_create_resized(column_type, 0, sizeof(int), &resized_column_type);
	MPI_Type_commit(&resized_column_type);

	process_parts = k / size; //koliko kolona svaki proces dobija

	//sad se tek pravi tip sa vise kolona sa razmakom size
	MPI_Type_vector(process_parts, 1, size, resized_column_type, &cyclic_column_type);
	MPI_Type_commit(&cyclic_column_type);

	//pa sad i za njega resized tip
	MPI_Type_create_resized(cyclic_column_type, 0, sizeof(int), &scatter);
	MPI_Type_commit(&scatter);

	//sad sme Scatter
	MPI_Scatter(&B[0][0], 1, scatter, recv_columns, process_parts * s, MPI_INT, root, MPI_COMM_WORLD);

	//sad svaki proces radi lokalno izracunavanje

	//postavljanje na 0
	for (i = 0; i < n; i++)
	{
		for (j = 0; j < k; j++)
		{
			local_c[i][j] = 0;
		}
	}

	//RACUNANJE
	for (int t = 0; t < process_parts; t++)
	{
		for (i = 0; i < n; i++)
		{
			int real_col = t * size + myrank;
			for (j = 0; j < s; j++) //broj kolona u A i broj vrsta u B
			{
				local_c[i][real_col] += A[i][j] * recv_columns[t * s + j];
			}
		}
	}

	//saberi sve lokalne rezultate u jedan konacan
	MPI_Reduce(&local_c[0][0], &C[0][0], n * k, MPI_INT, MPI_SUM, root, MPI_COMM_WORLD);

	if (myrank == root)
	{
		printf("Ja sam proces %d. Konacna matrica:\n", myrank);
		for (i = 0; i < n; i++)
		{
			for (j = 0; j < k; j++)
			{
				printf("%d ", C[i][j]);
			}
			printf("\n");
		}
	}

	MPI_Finalize();
	return 0;
}

//Ocekivani rezultat:
//55 110 165 220 275 330
//70 140 210 280 350 420
//85 170 255 340 425 510
