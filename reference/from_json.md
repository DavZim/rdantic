# Parse JSON and validate it

JSON arrays become R vectors; arrays of objects can be parsed by a frame
type as data frames.

## Usage

``` r
from_json(t, txt)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- txt:

  JSON text or input accepted by
  [`jsonlite::fromJSON()`](https://rdrr.io/pkg/jsonlite/man/fromJSON.html).

## Value

The validated value.

## See also

[`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md),
[`from_list()`](https://davzim.github.io/rdantic/reference/from_list.md),
[`try_parse()`](https://davzim.github.io/rdantic/reference/try_parse.md)

## Examples

``` r
Reading <- struct("Reading", station = chr[1], celsius = num[1])
from_json(Reading, '{"station": "KOA", "celsius": 21.5}')
#> <Reading>
#>   station : "KOA"
#>   celsius : 21.5
#> 
from_json(map_of(int[1]), '{"cpu": 4, "memory": 16}')
#> $cpu
#> [1] 4
#> 
#> $memory
#> [1] 16
#> 
try(from_json(Reading, '{"station": ["a", "b"], "celsius": 21.5}'))
#> Error : 1 validation problem in Reading
#>   $station  expected chr[1], got list[2]  -- length is 2, not 1
```
