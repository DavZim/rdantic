# Containers: lists, maps and frames

``` r

library(rdantic)
#> 
#> Attaching package: 'rdantic'
#> The following object is masked from 'package:graphics':
#> 
#>     frame
#> The following object is masked from 'package:base':
#> 
#>     date
```

| Data | Type |
|----|----|
| unnamed list, one element type | `list_of(T)` |
| named list, any keys, one value type | `map_of(T)` |
| named list, fixed keys | `list_of(a = T, b = T)` |
| rows and columns | `frame(col = T, ...)` |
| a record with a name and class | [`struct()`](https://davzim.github.io/rdantic/reference/struct.md), see [`vignette("structs")`](https://davzim.github.io/rdantic/articles/structs.md) |

## `list_of(T)`

Every element must be `T` (eg. `chr[1]`, `int[2]`, `dbl[3]`, but can
also be `list_of(T)` or `map_of(T)` etc.). The list itself must be
unnamed, like `list("a", "b")` and not `list(a = "x")`:

``` r

tags <- list_of(chr[1])

# unnamed list, every element is a string
tags(list("a", "b"))
#> [[1]]
#> [1] "a"
#> 
#> [[2]]
#> [1] "b"

# one element has the wrong type
tags(list("a", 2))
#> Error:
#> ! 1 validation problem in list_of(chr[1])
#>   [[2]]  expected chr[1], got num[1] 2
```

A list with names is a different shape: a lookup from key to value.
[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md)
rejects it, even if every value has the right type. The message points
you to
[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md):

``` r

# same values, but named
tags(list(first = "a", second = "b"))
#> Error:
#> ! 1 validation problem in list_of(chr[1])
#>   <value>  expected list_of(chr[1]), got list[2]  -- a named list is map_of(), not list_of()

# one name is enough
tags(list("a", second = "b"))
#> Error:
#> ! 1 validation problem in list_of(chr[1])
#>   <value>  expected list_of(chr[1]), got list[2]  -- a named list is map_of(), not list_of()

# map_of() accepts it
map_of(chr[1])(list(first = "a", second = "b"))
#> $first
#> [1] "a"
#> 
#> $second
#> [1] "b"
```

## `map_of(T)`

The keys can be anything, but every value must be `T`. The error names
the key that failed:

``` r

stock <- map_of(int[1][. >= 0])
stock(list(apple = 12, pear = 0))
#> $apple
#> [1] 12
#> 
#> $pear
#> [1] 0
stock(list(apple = 12, kiwi = -3, plum = "many"))
#> Error:
#> ! 2 validation problems in map_of(int[1][. >= 0])
#>   $kiwi  expected int[1][. >= 0], got num[1] -3
#>   $plum  expected int[1][. >= 0], got chr[1] "many"  -- strings are never parsed implicitly
```

A JSON object with arbitrary keys parses into a
[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md):

``` r

from_json(map_of(int[1]), '{"apple": 12, "pear": 0, "fig": 7}')
#> $apple
#> [1] 12
#> 
#> $pear
#> [1] 0
#> 
#> $fig
#> [1] 7
```

## `list_of(a = T, b = T)`

Name the keys and give each its own type. The result is a plain named
list:

``` r

limits <- list_of(cpu = int[1][. < 12], memory = int[1][. < 128])

str(limits(list(cpu = 4, memory = 16)))
#> List of 2
#>  $ cpu   : int 4
#>  $ memory: int 16
limits(list(cpu = 16, memory = 512))
#> Error:
#> ! 2 validation problems in list_of(cpu, memory)
#>   $cpu     expected int[1][. < 12], got num[1] 16
#>   $memory  expected int[1][. < 128], got num[1] 512
limits(list(cpu = 4))
#> Error:
#> ! 1 validation problem in list_of(cpu, memory)
#>   $memory  expected int[1][. < 128], got <missing>
```

Defaults work as in
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md).
`.extra = "forbid"` rejects keys that are not declared:

``` r

cfg <- list_of(cpu = int[1] %default% 1L, .extra = "forbid")
cfg(list())
#> $cpu
#> [1] 1
cfg(list(cpu = 2, gpu = 1))
#> Error:
#> ! 1 validation problem in list_of(cpu)
#>   $gpu  expected <no such field>, got num[1] 1  -- did you mean `cpu`?
```

Ignoring is the default, so a typo is dropped and the real key is
reported as missing. With `"forbid"` the error names the typo:

``` r

limits <- list_of(cpu = int[1], mem = int[1])
strict <- list_of(cpu = int[1], mem = int[1], .extra = "forbid")

# memm is dropped, mem is missing
limits(list(cpu = 4, memm = 16))
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>

# memm is named as unknown
strict(list(cpu = 4, memm = 16))
#> Error:
#> ! 2 validation problems in list_of(cpu, mem)
#>   $memm  expected <no such field>, got num[1] 16  -- did you mean `mem`?
#>   $mem   expected int[1], got <missing>
```

If the record needs a name, a class or inheritance, use a struct.

## Which list?

The forms differ in what they say about the keys:

|  | keys | values |
|----|----|----|
| `list_of(T)` | none, the list is unnamed | all `T` |
| `map_of(T)` | any, but all must be named | all `T` |
| `list_of(a = T, b = U)` | exactly these, `a` and `b` | one type per key |
| `struct(a = T, b = U)` | exactly these, `a` and `b` | one type per key, plus a name, defaults and methods |

[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md) takes
one type, never named arguments, so `map_of(cpu = int[1])` is an error.
Use `list_of(cpu = int[1])` for that.

The same data against all of them:

``` r

unnamed <- list(4, 16)
named   <- list(cpu = 4, mem = 16)

# list_of(T): a sequence, names are not allowed
list_of(int[1])(unnamed)
#> [[1]]
#> [1] 4
#> 
#> [[2]]
#> [1] 16
list_of(int[1])(named)
#> Error:
#> ! 1 validation problem in list_of(int[1])
#>   <value>  expected list_of(int[1]), got list[2]  -- a named list is map_of(), not list_of()

# map_of(T): a lookup, every element needs a name
map_of(int[1])(named)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
map_of(int[1])(unnamed)
#> Error:
#> ! 1 validation problem in map_of(int[1])
#>   <value>  expected map_of(int[1]), got list[2]  -- every key must be named

# list_of(cpu = T, mem = T): a record with known keys
list_of(cpu = int[1], mem = int[1])(named)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
list_of(cpu = int[1], mem = int[1])(unnamed)
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   <value>  expected list_of(cpu, mem), got unnamed values

# struct(cpu = T, mem = T): the same record with a name, built with from_list()
Server <- struct("Server", cpu = int[1], mem = int[1])
from_list(Server, named)
#> <Server>
#>   cpu : 4L
#>   mem : 16L
from_list(Server, unnamed)
#> Error:
#> ! 1 validation problem in Server
#>   <value>  expected <Server>, got unnamed values
```

`list_of(cpu = ..)` returns a plain list. A struct returns a typed
object that prints with its name, and its errors say `Server` instead of
`list_of(cpu, mem)`. Both can be nested in other types. Use
[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md) for
a quick shape, and a struct when the record has a name worth keeping.

The number of keys is where they differ most.
[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md)
accepts any keys, including new ones. The fixed form requires its keys
and ignores the others:

``` r

more <- list(cpu = 4, mem = 16, gpu = 1)

# any keys: gpu is just another entry
map_of(int[1])(more)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
#> 
#> $gpu
#> [1] 1

# fixed keys: gpu is not declared, so it is dropped
list_of(cpu = int[1], mem = int[1])(more)
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16

# fixed keys: a declared key is required
list_of(cpu = int[1], mem = int[1])(list(cpu = 4))
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>

# any keys: an empty map is fine
map_of(int[1])(list())
#> named list()
```

## `frame(col = T, ...)`

A data frame with typed columns. Each column is a vector, so `[ ]` works
on it:

``` r

roster <- frame(id = int, name = chr[. != ""])

roster(data.frame(id = c(1, 2), name = c("Ada", "Bob")))
#>   id name
#> 1  1  Ada
#> 2  2  Bob
roster(data.frame(id = 1))
#> Error:
#> ! 1 validation problem in frame(id, name)
#>   $name  expected chr[. != ""], got <missing column>
roster(data.frame(id = 1, name = ""))
#> Error:
#> ! 1 validation problem in frame(id, name)
#>   $name  expected chr[. != ""], got chr[1] ""
```

A rule on the whole frame can compare columns. Inside `[ ]`, `.` is the
data frame:

``` r

pay <- frame(name = chr, gross = num, net = num)[all(.$net <= .$gross)]

pay(data.frame(name = "Ada", gross = 100, net = 80))
#>   name gross net
#> 1  Ada   100  80
pay(data.frame(name = c("Ada", "Bob"), gross = c(100, 50), net = c(80, 90)))
#> Error:
#> ! 1 validation problem in frame(name, gross, net)[all(.$net <= .$gross)]
#>   <value>  expected frame(name, gross, net)[all(.$net <= .$gross)], got data.frame[2 x 3]  -- `.$net <= .$gross` fails at row 2
```

From JSON, an array of objects becomes a data frame. A missing key is an
error:

``` r

from_json(roster, '[{"id": 1, "name": "Ada"}, {"id": 2, "name": "Bob"}]')
#>   id name
#> 1  1  Ada
#> 2  2  Bob
from_json(roster, '[{"id": 1}]')
#> Error:
#> ! 1 validation problem in frame(id, name)
#>   $name  expected chr[. != ""], got <missing in row 1>
nrow(from_json(roster, "[]"))
#> [1] 0
```

`.extra = "forbid"` rejects columns that are not declared:

``` r

frame(id = int, .extra = "forbid")(data.frame(id = 1L, junk = 2))
#> Error:
#> ! 1 validation problem in frame(id)
#>   $junk  expected <no such column>, got num[1] 2
```

## Strict mode

Containers coerce like their element types do: a whole `4` is accepted
as `int[1]`. Unknown keys and columns are ignored by default.
`options(rdantic.strict = TRUE)` turns off coercion, so every element
needs its exact type. It does not change how unknown keys are handled,
that is what `.extra = "forbid"` is for.

``` r

limits <- list_of(cpu = int[1], memory = int[1])

# default: 4 becomes 4L, the extra key is dropped
str(limits(list(cpu = 4, memory = 16, gpu = 1)))
#> List of 2
#>  $ cpu   : int 4
#>  $ memory: int 16

# strict: no coercion, every element must already have the right type
options(rdantic.strict = TRUE)
limits(list(cpu = 4, memory = 16))
#> Error:
#> ! 2 validation problems in list_of(cpu, memory)
#>   $cpu     expected int[1], got num[1] 4  -- rdantic.strict = TRUE, so no coercion was attempted
#>   $memory  expected int[1], got num[1] 16  -- rdantic.strict = TRUE, so no coercion was attempted
limits(list(cpu = 4L, memory = 16L))
#> $cpu
#> [1] 4
#> 
#> $memory
#> [1] 16

# strict still drops unknown keys
str(limits(list(cpu = 4L, memory = 16L, gpu = 1L)))
#> List of 2
#>  $ cpu   : int 4
#>  $ memory: int 16
options(rdantic.strict = FALSE)

# .extra = "forbid": unknown keys are errors
list_of(cpu = int[1], .extra = "forbid")(list(cpu = 4, gpu = 1))
#> Error:
#> ! 1 validation problem in list_of(cpu)
#>   $gpu  expected <no such field>, got num[1] 1  -- did you mean `cpu`?
```

`rdantic.strict` also applies to
[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md) and
[`frame()`](https://davzim.github.io/rdantic/reference/frame.md). See
[`vignette("types-in-depth")`](https://davzim.github.io/rdantic/articles/types-in-depth.md)
for what is coerced.
