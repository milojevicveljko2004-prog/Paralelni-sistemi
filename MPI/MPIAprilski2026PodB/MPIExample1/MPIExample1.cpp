//April 2026 pod b. Proces salje studenta svim procesima
//Zadatak radi!
#include "mpi.h"
#include <stdio.h>
#include <string.h>

#define n 4
#define MAX 30

int main(int argc, char* argv[])
{
	struct {
		int brIndeksa;
		char ime[30];
		char prezime[30];
		float prosecnaOcena;
	} student;

	int myrank, size, root, i;
	MPI_Aint offset, addrIndeks, addrIme, addrPrezime, addrProsecnaOcena;
	MPI_Datatype student_type;

	MPI_Init(&argc, &argv);
	MPI_Comm_rank(MPI_COMM_WORLD, &myrank);
	MPI_Comm_size(MPI_COMM_WORLD, &size);

	root = 0;

	if (myrank == root)
	{
		//inicijalizuj studenta
		student.brIndeksa = 12345;
		strcpy(student.ime, "Marko");
		strcpy(student.prezime, "Markovic");
		student.prosecnaOcena = 8.5;
	}

	//potrebno je napraviti izvedeni tip za studenta MPI_Type_struct
	int blocklens[n] = { 1, MAX, MAX, 1 };
	MPI_Datatype types[n] = { MPI_INT, MPI_CHAR, MPI_CHAR, MPI_FLOAT };

	MPI_Get_address(&student, &offset);
	MPI_Get_address(&student.brIndeksa, &addrIndeks);
	MPI_Get_address(&student.ime, &addrIme);
	MPI_Get_address(&student.prezime, &addrPrezime);
	MPI_Get_address(&student.prosecnaOcena, &addrProsecnaOcena);

	MPI_Aint offsets[n] = { addrIndeks - offset, addrIme - offset, addrPrezime - offset, addrProsecnaOcena - offset };

	MPI_Type_create_struct(n, blocklens, offsets, types, &student_type);
	MPI_Type_commit(&student_type);

	//sad prosledi studenta svim drugim procesima
	MPI_Bcast(&student, 1, student_type, root, MPI_COMM_WORLD);

	//svi procesi bi sad trebali da imaju studenta
	printf("Ja sam proces %d. Moj student je:\n", myrank);
	printf("%d ", student.brIndeksa);
	printf("%s ", student.ime);
	printf("%s ", student.prezime);
	printf("%f", student.prosecnaOcena);
	printf("\n");
	
	MPI_Finalize();
	return 0;
}
