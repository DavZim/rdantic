# Date and time types

`date` accepts `Date` values and ISO dates. `datetime` accepts `POSIXct`
values and ISO date-times.

## Usage

``` r
date(x)

datetime(x)
```

## Format

Objects of class `type`.

## Arguments

- x:

  Value to validate.

## See also

[primitives](https://davzim.github.io/rdantic/reference/primitives.md),
[`fct()`](https://davzim.github.io/rdantic/reference/fct.md)

## Examples

``` r
# ISO text is parsed, Date objects pass as they are
date("2024-05-17")
#> [1] "2024-05-17"
date(as.Date("2024-05-17"))
#> [1] "2024-05-17"
datetime("2024-05-17T09:30:00")
#> [1] "2024-05-17 09:30:00 UTC"

# text that does not parse is an error, never a silent NA
try(date("17/05/2024"))
#> Error : 1 validation problem in date
#>   <value>  expected date, got chr[1] "17/05/2024"  -- expected YYYY-MM-DD

# numbers are not dates, and dates are not numbers
try(date(19860))
#> Error : 1 validation problem in date
#>   <value>  expected date, got num[1] 19860  -- wrap it explicitly: as.Date()
try(num(Sys.Date()))
#> Error : 1 validation problem in num
#>   <value>  expected num, got date[1] "2026-12-14"  -- a <Date> is never silently unclassed

# [1] fixes the length, vectors work too
date[1]
#> <type> date[1]
parse_as(date, c("2024-01-01", "2024-06-30"))
#> [1] "2024-01-01" "2024-06-30"
try(date[1](c("2024-01-01", "2024-06-30")))
#> Error : 1 validation problem in date[1]
#>   <value>  expected date[1], got chr[2]  -- length is 2, not 1
```
