# Parse a list into a struct

Nested lists are parsed as nested structs. Unknown fields are ignored
unless the struct uses `.extra = "forbid"`.

## Usage

``` r
from_list(struct, x)
```

## Arguments

- struct:

  A struct or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- x:

  A named list.

## Value

A struct instance.

## See also

[`from_json()`](https://davzim.github.io/rdantic/reference/from_json.md),
[`try_parse()`](https://davzim.github.io/rdantic/reference/try_parse.md)

## Examples

``` r
Message <- struct("Message", topic = chr[1], size = int[1])
from_list(Message, list(topic = "orders", size = 12))
#> <Message>
#>   topic : "orders"
#>   size  : 12L
#> 
try(from_list(Message, list(topic = "orders")))
#> Error : 1 validation problem in Message
#>   $size  expected int[1], got <missing>
```
