# Structs: modeling records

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

Structs bundle related values into one object and check them together,
e.g. a parsed API response or a config.
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md)
returns a constructor, and the constructor is a type, so structs can be
used anywhere a type can. This vignette uses one `User` struct
throughout.

## Define and create

``` r

User <- struct("User",
  id    = int[1][. > 0],
  name  = chr[1],
  email = chr[1][grepl("@", ., fixed = TRUE)],
  age   = int[1] | NULL,
  role  = one_of("admin", "user") %default% "user",
  tags  = chr %default% character()
)
User
#> <struct> User
#>   id    : int[1][. > 0]
#>   name  : chr[1]
#>   email : chr[1][grepl("@", ., fixed = TRUE)]
#>   age   : int[1] | NULL
#>   role  : one_of("admin", "user") = "user"
#>   tags  : chr = character(0)
```

The constructor has real arguments, so autocomplete works in your
editor:

``` r

ada <- User(id = 1, name = "Ada", email = "ada@lovelace.org")
ada
#> <User>
#>   id    : 1L
#>   name  : "Ada"
#>   email : "ada@lovelace.org"
#>   age   : NULL
#>   role  : "user"
#>   tags  : character(0)
```

A field is required unless it has a default or accepts `NULL`. A bad
call reports every problem:

``` r

User(name = 42, email = "nope", role = "sudo")
#> Error:
#> ! 4 validation problems in User
#>   $id     expected int[1][. > 0], got <missing>
#>   $name   expected chr[1], got num[1] 42
#>   $email  expected chr[1][grepl("@", ., fixed = TRUE)], got chr[1] "nope"
#>   $role   expected one_of("admin", "user"), got chr[1] "sudo"
```

## Instances stay valid

Assignment is checked like construction, and unknown fields are
rejected, so a typo can’t create or read the wrong field. `$<-`, `[[<-`
and `[<-` all check:

``` r

ada$age <- 36L
ada$age
#> [1] 36
ada$age <- "thirty-six"
#> Error:
#> ! 1 validation problem in User
#>   $age  expected int[1] | NULL, got chr[1] "thirty-six"  -- strings are never parsed implicitly
ada["age"] <- "thirty-six"
#> Error:
#> ! 1 validation problem in User
#>   $age  expected int[1] | NULL, got chr[1] "thirty-six"  -- strings are never parsed implicitly
ada$title <- "Countess"
#> Error:
#> ! 1 validation problem in User
#>   $title  expected <no such field>, got chr[1] "Countess"
# matching of names is strict
ada$nam
#> Error:
#> ! <User> has no field `nam` -- did you mean `name`?
#>   fields: id, name, email, age, role, tags
```

Instances are plain lists with a class, so they copy on modify:

``` r

copy <- ada
copy$name <- "Grace"
c(ada$name, copy$name)
#> [1] "Ada"   "Grace"
```

## Nesting

Where a struct is expected, a plain list is parsed into it:

``` r

Team <- struct("Team", lead = User, members = list_of(User))

team <- Team(
  lead    = list(id = 1, name = "Ada", email = "ada@lovelace.org"),
  members = list(list(id = 2, name = "Bob", email = "bob@example.org"))
)
team |> print(max_level = 1)
#> <Team>
#>   lead    : <User>
#>   members : <list of 1>
team
#> <Team>
#>   lead    : <User>
#>       id    : 1L
#>       name  : "Ada"
#>       email : "ada@lovelace.org"
#>       age   : NULL
#>       role  : "user"
#>       tags  : character(0)
#>   members : <list of 1>
#>       [[1]] : <User>
#>           id    : 2L
#>           name  : "Bob"
#>           email : "bob@example.org"
#>           age   : NULL
#>           role  : "user"
#>           tags  : character(0)
```

Printing expands nested structs and list elements recursively by
default. Set `max_level` to limit expansion. The root is level 1, so
`max_level = 1` summarizes nested values; `max_level = 2` expands direct
nested structs and lists, but summarizes structs inside those lists.

Mistakes at any depth are reported together, with their path:

``` r

Team(
  lead    = list(id = 1, name = "Ada", email = "ada.lovelace"),
  members = list(list(id = 2, name = "Bob", email = "b@b", age = 34.5))
)
#> Error:
#> ! 2 validation problems in Team
#>   $lead$email        expected chr[1][grepl("@", ., fixed = TRUE)], got chr[1] "ada.lovelace"
#>   $members[[1]]$age  expected int[1] | NULL, got num[1] 34.5  -- not a whole number
```

## Self reference and recursion

A struct can’t use its own name as a value while it is being defined.
`opt("Name")` refers to it by name instead and is resolved on first use:

``` r

# note `next` is reserved in R
Node <- struct("Node", value = int[1], nxt = opt("Node"))
Node(value = 1, nxt = list(value = 2))
#> <Node>
#>   value : 1L
#>   nxt   : <Node>
#>       value : 2L
#>       nxt   : NULL
```

`ref("Name")` is the non-optional version.

The name is looked up like a variable, so assign the struct to a
variable with the same name:

``` r

Tree <- struct("Branch", label = chr[1], kids = list_of(ref("Branch")))
Tree(label = "root", kids = list(list(label = "leaf", kids = list())))
#> <Branch>
#>   label : "root"
#>   kids  : <list of 1>
#>       [[1]] : <Branch>
#>           label : "leaf"
#>           kids  : <list of 0>
```

Here `ref("Branch")` is found only through a session-wide fallback. That
works, but it is shared with everything else in the session.
`Branch <- struct("Branch", ...)` is looked up locally and cannot
collide with a `Branch` in another package.

This is also the only case where redefining a struct warns: a
[`ref()`](https://davzim.github.io/rdantic/reference/ref.md) that was
resolved through the session-wide fallback keeps the old definition when
you define the struct again. Redefining a struct that nobody refers to
by name is silent, and so is S7 conversion with
[`extend()`](https://davzim.github.io/rdantic/reference/extend.md).

## Inheritance

[`extend()`](https://davzim.github.io/rdantic/reference/extend.md) adds
fields to a struct. The child is accepted wherever the parent is. Repeat
a field name to change its type:

``` r

Animal <- struct("Animal", name = chr[1], legs = int[1] %default% 4L)
Bird   <- extend(Animal, "Bird", can_fly = lgl[1])

tweety <- Bird(name = "Tweety", legs = 2, can_fly = TRUE)
inherits(tweety, "Animal")
#> [1] TRUE

fields(extend(Animal, "Centipede", legs = int[1][. > 50]))
#> [1] "name" "legs"
```

## Partial input

[`partial()`](https://davzim.github.io/rdantic/reference/partial.md)
makes every field optional and drops defaults. Use it for updates where
only the supplied keys matter:

``` r

Post      <- struct("Post", title = chr[1], draft = lgl[1] %default% TRUE)
PostPatch <- partial(Post)

patch <- PostPatch(title = "New title")
patch$title
#> [1] "New title"
patch$draft   # NULL, not TRUE
#> NULL
```

## Unknown keys

When parsing a list, unknown keys are ignored by default, as in
pydantic. This keeps JSON from a subclass parsable as its parent.
`.extra = "forbid"` rejects them:

``` r

Strict <- struct("Strict", x = int[1], .extra = "forbid")
from_list(Strict, list(x = 1, y = 2))
#> Error:
#> ! 1 validation problem in Strict
#>   $y  expected <no such field>, got num[1] 2  -- did you mean `x`?
```

## Back to plain lists

[`fields()`](https://davzim.github.io/rdantic/reference/fields.md) gives
the field names.
[`to_list()`](https://davzim.github.io/rdantic/reference/to_list.md)
converts an instance, and nested instances, to plain named lists:

``` r

Pin  <- struct("Pin", lat = num[1], lon = num[1])
Trip <- struct("Trip", from = Pin, to = Pin)
trip <- Trip(from = Pin(lat = 1, lon = 2), to = Pin(lat = 3, lon = 4))

fields(Trip)
#> [1] "from" "to"
str(to_list(trip))
#> List of 2
#>  $ from:List of 2
#>   ..$ lat: num 1
#>   ..$ lon: num 2
#>  $ to  :List of 2
#>   ..$ lat: num 3
#>   ..$ lon: num 4
```

The field names `.args`, `.spec_`, and `.spec_env_` are reserved for
rdantic internals and are rejected:

``` r

struct("Broken", .args = int[1])
#> Error:
#> ! field name `.args` is reserved for rdantic's internals; choose a different name
```

For JSON see
[`vignette("json-and-schemas")`](https://davzim.github.io/rdantic/articles/json-and-schemas.md).
For handling errors see
[`vignette("errors-and-validation")`](https://davzim.github.io/rdantic/articles/errors-and-validation.md).
For an overview of the type system, see [Types in
depth](https://davzim.github.io/rdantic/articles/types-in-depth.md).
