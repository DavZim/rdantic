
# rdantic

<!-- badges: start -->

[![R-CMD-check](https://github.com/DavZim/rdantic/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/DavZim/rdantic/actions/workflows/R-CMD-check.yaml)
[![CRAN
status](https://www.r-pkg.org/badges/version/rdantic)](https://cran.r-project.org/package=rdantic)
<!-- badges: end -->

Declare what your data looks like once, and check it where it enters
your code. Inspired by
[pydantic](https://pydantic.dev/docs/validation/latest/get-started/)
validation, written in base R.

``` r
# DEV version
# install.packages("pak")
# pak::pak("DavZim/rdantic")

# CRAN version
install.packages("rdantic")
```

## Why

Plain R computes with whatever it gets:

``` r
payload <- list(id = "1042", qty = 3, unit_price = 19.99, coupon = 1.2)

total <- function(o) o$qty * o$unit_price * (1 - o$coupon)
total(payload)
#> [1] -11.994
```

A negative total, no error. `id` is a string and `coupon` is above 1,
but nothing says so until the number shows up in a report.

With rdantic you declare the shape once:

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

Order <- struct("Order",
  id         = int[1][. > 0],            # one integer, above 0
  qty        = int[1][. > 0],
  unit_price = num[1][. >= 0],
  coupon     = num[1][0 <= . & . <= 1] %default% 0
)
```

Bad data fails with every problem at once, each with the field and the
broken rule:

``` r
Order(id = "1042", qty = 3, unit_price = 19.99, coupon = 1.2)
#> Error:
#> ! 2 validation problems in Order
#>   $id      expected int[1][. > 0], got chr[1] "1042"  -- strings are never parsed implicitly
#>   $coupon  expected num[1][0 <= . & . <= 1], got num[1] 1.2
```

Good data passes. Values are converted only when nothing is lost, here
the double `1042` becomes the integer `1042L`:

``` r
order <- Order(id = 1042, qty = 3, unit_price = 19.99)
order
#> <Order>
#>   id         : 1042L
#>   qty        : 3L
#>   unit_price : 19.99
#>   coupon     : 0
```

An `Order` stays valid after it is created:

``` r
order$qty <- 0
#> Error:
#> ! 1 validation problem in Order
#>   $qty  expected int[1][. > 0], got num[1] 0
```

Functions can check their arguments and their result:

``` r
net <- fn(o = Order, ~ num[1][. >= 0], {
  o$qty * o$unit_price * (1 - o$coupon)
})

net(order)
#> [1] 59.97
net(payload)   # a plain list is parsed as an Order first, so it fails the same way
#> Error:
#> ! 2 validation problems in net()
#>   o$id      expected int[1][. > 0], got chr[1] "1042"  -- strings are never parsed implicitly
#>   o$coupon  expected num[1][0 <= . & . <= 1], got num[1] 1.2
```

The same declaration gives you a JSON Schema and a JSON parser. This is
handy for structured output from LLMs: send the schema, then validate
the reply.

``` r
to_json(schema(Order))
#> {
#>   "type": "object",
#>   "title": "Order",
#>   "properties": {
#>     "id": {
#>       "type": "integer",
#>       "description": "satisfies . > 0"
#>     },
#>     "qty": {
#>       "type": "integer",
#>       "description": "satisfies . > 0"
#>     },
#>     "unit_price": {
#>       "type": "number",
#>       "description": "satisfies . >= 0"
#>     },
#>     "coupon": {
#>       "type": "number",
#>       "description": "satisfies 0 <= . & . <= 1"
#>     }
#>   },
#>   "required": [
#>     "id",
#>     "qty",
#>     "unit_price"
#>   ],
#>   "additionalProperties": false
#> }

from_json(Order, '{"id": 1, "qty": -2, "unit_price": 5}')
#> Error:
#> ! 1 validation problem in Order
#>   $qty  expected int[1][. > 0], got int[1] -2L
```

## Concepts

rdantic has three building blocks:

  - **Types** check one value, e.g. `int[1]` or `chr`. Use them to catch
    wrong input at the point it enters your code.
  - **Structs** combine named fields into a validated object. Use them
    for data with a known shape, like API responses, configs or LLM
    output.
  - **Typed functions** check their arguments and return value. Use them
    at the edges of your code, so bad data fails with a clear message
    and not three calls later.

### Types

Types say what data is allowed. Call a type on a value to check it, or
use it as a field in `struct()` or an argument in `fn()`.

| Type                                   | Accepts                                     | More                                                                                  |
| -------------------------------------- | ------------------------------------------- | ------------------------------------------------------------------------------------- |
| `int`, `num`, `chr`, `lgl`             | atomic vectors of any length                | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `T[n]`, `T[rule]`                      | `T` with a fixed length or a rule           | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `A \| B`, `opt(T)`                     | either type, or `T` or `NULL`               | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `T %default% x`                        | `T`, with a default for missing values      | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `one_of("a", "b")`                     | exactly these values                        | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `no_na(T)`                             | `T` without `NA`                            | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `anything`, `null_t`                   | any value, only `NULL`                      | [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)       |
| `list_of(T)`, `map_of(T)`              | unnamed list, named list of `T`             | [containers](https://davzim.github.io/rdantic/articles/containers.html)               |
| `list_of(a = T, b = T)`                | list with fixed keys                        | [containers](https://davzim.github.io/rdantic/articles/containers.html)               |
| `frame(col = T, ...)`                  | data.frame with typed columns               | [containers](https://davzim.github.io/rdantic/articles/containers.html)               |
| `date`, `datetime`, `fct(...)`         | `Date`, `POSIXct`, factor with fixed levels | [temporal-types](https://davzim.github.io/rdantic/articles/temporal-types.html)       |
| `struct("Name", f = T)`, `ref("Name")` | record, reference to a struct by name       | [structs](https://davzim.github.io/rdantic/articles/structs.html)                     |
| `fn_type(a = T, ~ R)`                  | a function with this signature              | [typed-functions](https://davzim.github.io/rdantic/articles/typed-functions.html)     |
| `type_from()`, `new_type()`            | your own rule                               | [extending-rdantic](https://davzim.github.io/rdantic/articles/extending-rdantic.html) |
| S7 class                               | an S7 object                                | [s7](https://davzim.github.io/rdantic/articles/s7.html)                               |

More details are in the vignette named in the last column.

#### Examples

``` r
int(c(1, 2, 3))      # whole doubles become integers
#> [1] 1 2 3
int(1.5)             # but nothing gets rounded
#> Error:
#> ! 1 validation problem in int
#>   <value>  expected int, got num[1] 1.5  -- not a whole number
int("3")             # and strings are never parsed
#> Error:
#> ! 1 validation problem in int
#>   <value>  expected int, got chr[1] "3"  -- strings are never parsed implicitly
```

`[ ]` fixes the length or adds a rule, `|` allows alternatives. Without
`[ ]` there is no size check: `int` accepts any length, including zero.

``` r
int[2](c(1, 2))
#> [1] 1 2
int[2](1)
#> Error:
#> ! 1 validation problem in int[2]
#>   <value>  expected int[2], got num[1] 1  -- length is 1, not 2

int(integer(0))
#> integer(0)

num[. > 0](c(1, -2))              # `.` is the value
#> Error:
#> ! 1 validation problem in num[. > 0]
#>   <value>  expected num[. > 0], got num[2]  -- fails at element 2

(int[1] | chr[1])("seven")
#> [1] "seven"
(int[1] | NULL)(NULL)             # `| NULL` makes a value optional
#> NULL
```

`[1]` matters: a vector where a single value was meant is a common
source of recycling bugs.

Other building blocks:

``` r
# exact values
one_of("low", "high")("low")
#> [1] "low"
one_of("low", "high")("mid")
#> Error:
#> ! 1 validation problem in one_of("low", "high")
#>   <value>  expected one_of("low", "high"), got chr[1] "mid"

# rejects NA
no_na(num)(c(1, 2))
#> [1] 1 2
no_na(num)(c(1, NA))
#> Error:
#> ! 1 validation problem in no_na(num)
#>   <value>  expected no_na(num), got num[2]  -- contains NA

# unnamed list, all elements the same type
list_of(chr[1])(list("a", "b"))
#> [[1]]
#> [1] "a"
#> 
#> [[2]]
#> [1] "b"
list_of(chr[1])(list("a", 2))
#> Error:
#> ! 1 validation problem in list_of(chr[1])
#>   [[2]]  expected chr[1], got num[1] 2
list_of(chr[1])(list("a", c("a", "b")))
#> Error:
#> ! 1 validation problem in list_of(chr[1])
#>   [[2]]  expected chr[1], got chr[2]  -- length is 2, not 1

# any keys, one value type
map_of(int[1])(list(cpu = 4, mem = 16))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
map_of(int[1])(list(cpu = 4, 16))
#> Error:
#> ! 1 validation problem in map_of(int[1])
#>   <value>  expected map_of(int[1]), got list[2]  -- every key must be named
map_of(int[1])(list(cpu = 4, mem = "lots"))
#> Error:
#> ! 1 validation problem in map_of(int[1])
#>   $mem  expected int[1], got chr[1] "lots"  -- strings are never parsed implicitly

# fixed keys
list_of(cpu = int[1], mem = int[1])(list(cpu = 4, mem = 16))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
list_of(cpu = int[1], mem = int[1])(list(cpu = 4))
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got <missing>
list_of(cpu = int[1], mem = int[1])(list(cpu = 4, mem = "lots"))
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   $mem  expected int[1], got chr[1] "lots"  -- strings are never parsed implicitly
list_of(cpu = int[1], mem = int[1])(list(cpu = 4, mem = 16, gpu = 10000))
#> $cpu
#> [1] 4
#> 
#> $mem
#> [1] 16
list_of(cpu = int[1], mem = int[1], .extra = "forbid")(list(cpu = 4, mem = 16, gpu = 10000))
#> Error:
#> ! 1 validation problem in list_of(cpu, mem)
#>   $gpu  expected <no such field>, got num[1] 10000  -- did you mean `cpu`?

# data.frame with typed columns
frame(id = int, name = chr)(data.frame(id = 1, name = "Ada"))
#>   id name
#> 1  1  Ada
frame(id = int, name = chr)(data.frame(id = 1))
#> Error:
#> ! 1 validation problem in frame(id, name)
#>   $name  expected chr, got <missing column>
frame(id = int, name = chr)(data.frame(id = 1, name = "Ada", profession = "Engineer"))
#>   id name profession
#> 1  1  Ada   Engineer
frame(id = int, name = chr, .extra = "forbid")(data.frame(id = 1, name = "Ada", profession = "Engineer"))
#> Error:
#> ! 1 validation problem in frame(id, name)
#>   $profession  expected <no such column>, got chr[1] "Engineer"

# dates: Date objects pass, ISO-8601 text (YYYY-MM-DD) is parsed to a Date
class(date("2024-05-17"))
#> [1] "Date"
date(as.Date("2024-05-17"))
#> [1] "2024-05-17"
datetime("2024-05-17T09:30:00")      # datetime does the same for POSIXct
#> [1] "2024-05-17 09:30:00 UTC"
date("17/05/2024")                   # other layouts are an error, never NA
#> Error:
#> ! 1 validation problem in date
#>   <value>  expected date, got chr[1] "17/05/2024"  -- expected YYYY-MM-DD
date(19860)                          # numbers are not dates
#> Error:
#> ! 1 validation problem in date
#>   <value>  expected date, got num[1] 19860  -- wrap it explicitly: as.Date()

# factors: `fct()` creates factors with fixed levels
fct("low", "high")("low")            # factors with fixed levels: text is converted
#> [1] low
#> Levels: low high
fct(c("low", "high"))("low") 
#> [1] low
#> Levels: low high
fct("low", "high")("mid")
#> Error:
#> ! 1 validation problem in fct("low", "high")
#>   <value>  expected fct("low", "high"), got chr[1] "mid"  -- levels are low, high
```

Need something else? `type_from()` takes any predicate:

``` r
hex <- type_from("hex", function(x) is.character(x) && all(grepl("^#[0-9a-f]{6}$", x)))
hex("#00ff99")
#> [1] "#00ff99"
hex("green")
#> Error:
#> ! 1 validation problem in hex
#>   <value>  expected hex, got chr[1] "green"

# a typed function works as the predicate too, and checks its own input
hex <- type_from(
  "hex",
  fn(x = chr[1], ~ lgl[1], { grepl("^#[0-9a-f]{6}$", x) })
)
hex("#00ff99")
#> [1] "#00ff99"
hex("green")
#> Error:
#> ! 1 validation problem in hex
#>   <value>  expected hex, got chr[1] "green"
hex(42)
#> Error:
#> ! 1 validation problem in test()
#>   x  expected chr[1], got num[1] 42
```

More in
[`vignette("types-in-depth")`](https://davzim.github.io/rdantic/articles/types-in-depth.html):
conversion rules, lengths, rules, unions, defaults and strict mode.

### Structs

Structs bundle related values into one object and check them together,
e.g. a parsed API response or a config. Fields are checked when you
create the object and again when you assign to one. It is a named list
with a class, so `$` and `[[` work as usual:

``` r
Point <- struct("Point", x = num[1], y = num[1])
p <- Point(x = 1, y = 2)
p$x
#> [1] 1
p$x <- "left"
#> Error:
#> ! 1 validation problem in Point
#>   $x  expected num[1], got chr[1] "left"  -- strings are never parsed implicitly
```

A struct is also a type, so structs nest. Where a struct is expected, a
plain list is accepted and parsed:

``` r
Pin  <- struct("Pin", lat = num[1], lon = num[1])
Trip <- struct("Trip", label = chr[1], stops = list_of(Pin))

Trip(label = "commute", stops = list(list(lat = 52.5, lon = 13.4)))
#> <Trip>
#>   label : "commute"
#>   stops : <list of 1>
#>       [[1]] : <Pin>
#>           lat : 52.5
#>           lon : 13.4

Trip(label = "commute", stops = list(list(lat = "north", lon = 13.4)))
#> Error:
#> ! 1 validation problem in Trip
#>   $stops[[1]]$lat  expected num[1], got chr[1] "north"  -- strings are never parsed implicitly
```

The path (`$stops[[1]]$lat`) points at the problem. The same error is a
condition of class `typed_error` with the details in `$problems`. If
wrong input is routine, use `try_parse()` or `is_valid()` instead of
catching errors:

``` r
r <- try_parse(Pin, list(lat = 1, lon = "x"))
r$ok
#> [1] FALSE
r$problems[[1]]$path
#> [1] "$lon"

is_valid(Pin, list(lat = 1, lon = 2))
#> [1] TRUE
```

Structs are not S7 classes. If you already use S7, an S7 class works as
a type too, see
[`vignette("s7")`](https://davzim.github.io/rdantic/articles/s7.html).

More in
[`vignette("structs")`](https://davzim.github.io/rdantic/articles/structs.html):
defaults, optional and recursive fields, `extend()` for inheritance,
`partial()` for patch input, and `.extra = "forbid"`.

### Typed functions

`fn()` makes functions that check their arguments and return value. Bad
input is rejected before the body runs, so errors show up where the data
came in. The argument and return types are the same types as above.
Arguments come first, then the return type, then the body:

``` r
# let's define a normal R function first
greet <- function(name, greeting = "Hello") {
  paste0(greeting, ", ", name, "!")
}

# now let's define the typed version
greet <- fn(
  # arguments: `name` is a required string, `greeting` falls back to "Hello"
  name = chr[1],
  greeting = chr[1] %default% "Hello",
  # return type: marked with `~`
  ~ chr[1],
  # body: same as in any normal R function
  {
    paste0(greeting, ", ", name, "!")
  }
)
greet
#> <fn> (name: chr[1], greeting: chr[1] = "Hello") -> chr[1]

# `body()` shows the checking code, `fn_body()` the code you wrote
fn_body(greet)
#> {
#>     paste0(greeting, ", ", name, "!")
#> }
formals(greet)
#> $name
#> 
#> 
#> $greeting
#> [1] "Hello"
attr(greet, "ret")
#> <type> chr[1]

# the same function, compact
greet <- fn(name = chr[1], greeting = chr[1] %default% "Hello", ~ chr[1], {
  paste0(greeting, ", ", name, "!")
})

greet("Ada")
#> [1] "Hello, Ada!"
greet("Ada", "Hi")
#> [1] "Hi, Ada!"
greet("Ada", greeting = "Hi")
#> [1] "Hi, Ada!"

# Wrong input is rejected before the body runs:
greet("Ada", 3)
#> Error:
#> ! 1 validation problem in greet()
#>   greeting  expected chr[1], got num[1] 3
greet("Ada", times = 4)
#> Error in `greet()`:
#> ! unused argument (times = 4)
greet(c("Ada", "Bob"))
#> Error:
#> ! 1 validation problem in greet()
#>   name  expected chr[1], got chr[2]  -- length is 2, not 1
greet(42)
#> Error:
#> ! 1 validation problem in greet()
#>   name  expected chr[1], got num[1] 42
```

The return type is checked as well. This function promises a string but
returns a number:

``` r
broken <- fn(x = num[1], ~ chr[1], {
  x * 2
})

broken(21)
#> Error:
#> ! 1 validation problem in broken()
#>   <return>  expected chr[1], got num[1] 42
```

Checks cost microseconds per call. `options(rdantic.check = FALSE)`
turns them off. See
[`vignette("typed-functions")`](https://davzim.github.io/rdantic/articles/typed-functions.html).

## JSON and schemas

This is most useful where data crosses a boundary: other languages, web
APIs, config files and LLMs. Declare the shape once, then use it to
describe the data to the other side and to check what comes back. For
LLM structured output with ellmer, see
[`vignette("ellmer")`](https://davzim.github.io/rdantic/articles/ellmer.html).

  - `to_json()` turns a struct into JSON, e.g. to send it to an API,
    write it to a file, or as structured output for an LLM. `[1]` fields
    become scalars and everything else becomes arrays (`auto_unbox =
    TRUE` in `jsonlite::toJSON()`).
  - `from_json()` turns incoming JSON into a struct, e.g. an API
    response or an LLM reply. It parses and validates in one step, so
    you get a valid object or an error immediately.
  - `schema()` returns the JSON Schema of a type, e.g. to document an
    API or tell an LLM what shape to answer with.

<!-- end list -->

``` r
Contact <- struct("Contact",
  .description = "A contact that represents a person.",
  name = chr[1]  %doc% "Full name of the person.",
  tags = chr %default% character()
)

to_json(Contact(name = "Ada", tags = "r"))
#> {
#>   "name": "Ada",
#>   "tags": ["r"]
#> }
from_json(Contact, '{"name": "Grace"}')
#> <Contact>
#>   name : "Grace"
#>   tags : character(0)
schema(Contact) |> str()
#> List of 6
#>  $ type                : chr "object"
#>  $ title               : chr "Contact"
#>  $ description         : chr "A contact that represents a person."
#>  $ properties          :List of 2
#>   ..$ name:List of 2
#>   .. ..$ type       : chr "string"
#>   .. ..$ description: chr "Full name of the person."
#>   ..$ tags:List of 2
#>   .. ..$ type : chr "array"
#>   .. ..$ items:List of 1
#>   .. .. ..$ type: chr "string"
#>  $ required            :List of 1
#>   ..$ : chr "name"
#>  $ additionalProperties: logi FALSE
to_json(schema(Contact))
#> {
#>   "type": "object",
#>   "title": "Contact",
#>   "description": "A contact that represents a person.",
#>   "properties": {
#>     "name": {
#>       "type": "string",
#>       "description": "Full name of the person."
#>     },
#>     "tags": {
#>       "type": "array",
#>       "items": {
#>         "type": "string"
#>       }
#>     }
#>   },
#>   "required": [
#>     "name"
#>   ],
#>   "additionalProperties": false
#> }
```

`%doc%` and `.description` end up in the schema, which is what an LLM
reads. For long texts, see `describe()` and
[`vignette("json-and-schemas")`](https://davzim.github.io/rdantic/articles/json-and-schemas.html).

## S7

[S7](https://rconsortium.github.io/S7/) is R’s modern class system. An
S7 class works wherever a type does, so you can keep existing classes
and still use `fn()`, `struct()` and `from_json()` with them. First the
rdantic way, a struct with two typed fields:

``` r
Account <- struct("Account",
  id = int[1][. > 0],
  credit = num[1] %default% 0
)

a <- Account(id = 1)
Account(id = 0)
#> Error:
#> ! 1 validation problem in Account
#>   $id  expected int[1][. > 0], got num[1] 0
Account(id = "a")
#> Error:
#> ! 1 validation problem in Account
#>   $id  expected int[1][. > 0], got chr[1] "a"  -- strings are never parsed implicitly
a$id <- 0
#> Error:
#> ! 1 validation problem in Account
#>   $id  expected int[1][. > 0], got num[1] 0
```

The same thing with plain S7. The class checks the same things and fails
at the same points: on creation and on assignment:

``` r
library(S7)

Account <- new_class("Account",
  properties = list(
    id = class_integer,
    credit = new_property(class_double, default = 0)
  ),
  validator = function(self) {
    if (length(self@id) != 1 || self@id <= 0) "@id must be a single positive integer"
  }
)

a <- Account(id = 1L)
Account(id = 0L)
#> Error in `Account()`:
#> ! <Account> object is invalid:
#> - @id must be a single positive integer
Account(id = "a")
#> Error in `Account()`:
#> ! <Account> object properties are invalid:
#> - @id must be <integer>, not <character>
a@id <- 0L
#> Error:
#> ! <Account> object is invalid:
#> - @id must be a single positive integer
```

`fn()` takes the S7 class like any other type. A plain list is parsed
into the class first, and anything else is rejected:

``` r
balance <- fn(acc = Account, ~ num[1], {
  acc@credit
})

balance(a)
#> [1] 0
balance(list(id = 1L))
#> [1] 0
balance(1)
#> Error:
#> ! 1 validation problem in balance()
#>   acc  expected <Account>, got num[1] 1
```

If you would rather declare the class with rdantic types, `s7_struct()`
does it in one line. More in
[`vignette("s7")`](https://davzim.github.io/rdantic/articles/s7.html).

## ellmer

[ellmer](https://ellmer.tidyverse.org/) can be used to ask an LLM for
structured output. `to_ellmer_type()` turns an rdantic struct into the
type ellmer expects, and the same struct validates the answer too.

``` r
library(ellmer)

AgeName <- struct(
  .name = "AgeName",
  .description = "A person's age and name",
  age  = int[1][. > 0] | NULL,
  name = (chr[1] | NULL) %doc% "First name, written in FuNnY cApTiOn"
)

# any ellmer chat object works
chat <- chat_openai()

# the model is told the shape of AgeName and answers in that shape
answer <- chat$chat_structured(
  "My name is Bob and I'm 30 years old",
  type = to_ellmer_type(AgeName)
)
answer
#> $age
#> [1] 30
#>
#> $name
#> [1] "bOb"

# the same struct validates the answer
from_list(AgeName, answer)
#> <AgeName>
#>   age  : 30L
#>   name : "bOb"

# the model only sees the type, rdantic enforces the rule (age > 0)
answer <- chat$chat_structured(
  "My name is Alice and I'm -5 years old",
  type = to_ellmer_type(AgeName)
)
from_list(AgeName, answer)
#> Error: 1 validation problem in AgeName
#>   $age  expected int[1][. > 0] | NULL, got int[1] -5L
```

More in
[`vignette("ellmer")`](https://davzim.github.io/rdantic/articles/ellmer.html).

## Vignettes

| Vignette                                                                                                                     | Content                                              |
| ---------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------- |
| [types-in-depth](https://davzim.github.io/rdantic/articles/types-in-depth.html)                                              | primitives, length, rules, unions, strict mode       |
| [containers](https://davzim.github.io/rdantic/articles/containers.html)                                                      | `list_of()`, `map_of()`, `frame()`                   |
| [structs](https://davzim.github.io/rdantic/articles/structs.html)                                                            | records, nesting, inheritance, patches               |
| [typed-functions](https://davzim.github.io/rdantic/articles/typed-functions.html)                                            | `fn()` and function types                            |
| [json-and-schemas](https://davzim.github.io/rdantic/articles/json-and-schemas.html)                                          | `to_json()`, `from_json()`, `schema()`, descriptions |
| [errors-and-validation](https://davzim.github.io/rdantic/articles/errors-and-validation.html)                                | `typed_error`, `try_parse()`, `is_valid()`           |
| [temporal-types](https://davzim.github.io/rdantic/articles/temporal-types.html)                                              | `date`, `datetime`, `fct()`                          |
| [extending-rdantic](https://davzim.github.io/rdantic/articles/extending-rdantic.html)                                        | `new_type()`                                         |
| [`s7`](https://davzim.github.io/rdantic/articles/s7.html), [`ellmer`](https://davzim.github.io/rdantic/articles/ellmer.html) | interop                                              |

## Cheat sheet

| Want                             | Write                                                              |
| -------------------------------- | ------------------------------------------------------------------ |
| integer, double, string, logical | `int`, `num`, `chr`, `lgl`                                         |
| exactly n elements               | `T[n]`                                                             |
| a rule                           | `T[. > 0]`, `chr[1][nchar(.) < 20]`                                |
| optional                         | `T \| NULL`, `opt(T)`                                              |
| either                           | `A \| B`                                                           |
| enum                             | `one_of("a", "b")`                                                 |
| default                          | `T %default% value`                                                |
| no `NA`                          | `no_na(T)`                                                         |
| list, map, fixed-key list        | `list_of(T)`, `map_of(T)`, `list_of(a = T, b = T)`                 |
| data.frame                       | `frame(col = T, ...)`                                              |
| record                           | `struct("Name", f = T, ...)`                                       |
| subclass, all fields optional    | `extend(S, "Sub", ...)`, `partial(S)`                              |
| self reference                   | `opt("Name")`, `ref("Name")`                                       |
| reject unknown keys              | `struct(..., .extra = "forbid")`                                   |
| typed function                   | `fn(a = T, ... = T, ~ Ret, { body })`                              |
| validate                         | `T(x)`, `parse_as(T, x)`, `from_list(S, x)`                        |
| validate without error           | `try_parse(T, x)`, `is_valid(T, x)`                                |
| describe                         | `T %doc% "text"`, `struct(.description = )`                        |
| JSON                             | `to_json(x)`, `from_json(T, txt)`, `schema(T)`                     |
| no coercion, no `fn()` checks    | `options(rdantic.strict = TRUE)`, `options(rdantic.check = FALSE)` |

## How it works

  - A type is a closure with a `spec` attribute. `T[...]` and `A | B`
    are the `[` and `Ops` methods of that class. There is no parser.
  - A struct is a constructor function. Instances are plain lists with a
    spec, so they copy on modify and work with `identical()`,
    `saveRDS()` and `str()`.
  - `fn()` moves the types off the formals and adds one check at the
    start and one around the return value.
  - Coercion is lossless: whole double to integer, integer to double,
    factor to character, ISO-8601 text to date. From JSON also: array of
    scalars to vector, array of objects to data frame.

## Not implemented

  - Discriminated unions (`{"type": "admin", ...}` picking the struct)
  - Generic structs
  - Cross-field validators
