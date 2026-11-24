#include <stdio.h>

static int is_leap(int year)
{
    return year % 400 == 0 || (year % 4 == 0 && year % 100 != 0);
}

static int days_in_month(int year, int month)
{
    static const int days[] = {31, 28, 31, 30, 31, 30,
                               31, 31, 30, 31, 30, 31};
    return days[month - 1] + (month == 2 && is_leap(year));
}

static int first_weekday(int year, int month)
{
    int weekday = 1; /* 1900-01-01 was Monday; Sunday is zero. */
    int y;
    int m;

    for (y = 1900; y < year; ++y)
    {
        weekday = (weekday + 1 + is_leap(y)) % 7;
    }
    for (m = 1; m < month; ++m)
    {
        weekday = (weekday + days_in_month(year, m)) % 7;
    }
    return weekday;
}

static void print_calendar(int year, int month)
{
    static const char *names[] = {
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    };
    int column = first_weekday(year, month);
    int days = days_in_month(year, month);
    int day;

    printf("\n%d %s\n", year, names[month - 1]);
    puts("Su  Mo  Tu  We  Th  Fr  Sa");
    for (day = 0; day < column; ++day)
    {
        printf("    ");
    }
    for (day = 1; day <= days; ++day)
    {
        printf("%4d", day);
        if (++column == 7)
        {
            putchar('\n');
            column = 0;
        }
    }
    if (column != 0)
    {
        putchar('\n');
    }
}

int main(void)
{
    int year;
    int month;

    printf("Please input year (1900-2099): ");
    if (scanf_s("%d", &year) != 1 || year < 1900 || year > 2099)
    {
        puts("Input error.");
        return 1;
    }
    printf("Please input month (1-12): ");
    if (scanf_s("%d", &month) != 1 || month < 1 || month > 12)
    {
        puts("Input error.");
        return 1;
    }

    print_calendar(year, month);
    return 0;
}
