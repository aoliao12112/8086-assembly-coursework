#include <stdint.h>
#include <stdio.h>

typedef struct SalaryRecord
{
    char year[5];
    uint32_t income;
    uint16_t employees;
    uint16_t average;
} SalaryRecord;

int main(void)
{
    static const char years[21][5] = {
        "1975", "1976", "1977", "1978", "1979", "1980", "1981",
        "1982", "1983", "1984", "1985", "1986", "1987", "1988",
        "1989", "1990", "1991", "1992", "1993", "1994", "1995"
    };
    static const uint32_t incomes[21] = {
        16, 22, 382, 1356, 2390, 8000, 16000, 24486, 50065, 97479,
        140417, 197514, 345980, 590827, 803530, 1183000, 1843000,
        2759000, 3753000, 4649000, 5937000
    };
    static const uint16_t employees[21] = {
        3, 7, 9, 13, 28, 38, 130, 220, 476, 778, 1001, 1442,
        2258, 2793, 4037, 5635, 8226, 11542, 14430, 15257, 17800
    };
    SalaryRecord table[21];
    int i;

    for (i = 0; i < 21; ++i)
    {
        table[i].year[0] = years[i][0];
        table[i].year[1] = years[i][1];
        table[i].year[2] = years[i][2];
        table[i].year[3] = years[i][3];
        table[i].year[4] = '\0';
        table[i].income = incomes[i];
        table[i].employees = employees[i];
        table[i].average = (uint16_t)(incomes[i] / employees[i]);
    }

    puts("Year\tIncome\tEmployees\tAverage");
    for (i = 0; i < 21; ++i)
    {
        printf("%s\t%u\t%u\t\t%u\n",
               table[i].year,
               (unsigned int)table[i].income,
               (unsigned int)table[i].employees,
               (unsigned int)table[i].average);
    }
    return 0;
}
