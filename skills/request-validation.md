# Request validation

Where each check on an incoming request belongs, for writing a validator or a handler and for reviewing one. The rule is the same in every stack; a section per stack says how it looks there.

## The rule

A request validator checks the request's **contract**: what a caller can get wrong by looking at the request alone.

- Contract: a required field is present, a format (e-mail, date, pattern), a length, a range, an enum value, a relation between fields of the same request (`To` after `From`, one of two fields filled).
- The validator reads only the request. Its inputs are the request, the clock (a date not in the future) and what shapes the messages (a localizer).

Every check that needs **state** runs in the handler (or the domain it calls):

- a referenced record exists (the branch, the client, the article with this id);
- a value is unique (e-mail, document number);
- a record is in a state that allows the action (the sale is not reversed, the day is not closed);
- the current user may do this to this record.

The handler loads the record it is going to use anyway, checks it, and reports a failure in the **same shape** as the validator: the same error type, keyed by the request field, with the message the client shows under that field. The caller cannot tell which of the two refused the request.

Why:

- **One read, one truth.** The handler reads the record once and uses what it checked. A validator that checks existence and a handler that loads the record read twice, and the record can change in between.
- **Business rules in one place.** A state check is a business rule; split between the validation pipeline and the handler, a rule is half in each, and the handler's reader no longer sees all of it.
- **Testable without a database.** A validator with no state is a unit test of the request; a state check is tested where the state is, in a functional test of the handler.

**Uniqueness also needs a constraint.** A handler check of uniqueness is still a race: two requests both pass `AnyAsync`, then both insert. The database's unique index is what holds; the handler check gives the readable message in the common case, and the handler also turns the constraint violation on insert into the same validation error. An existence check needs no extra step: the foreign key already holds it.

**A convention, not a library rule.** Validation libraries support state checks (FluentValidation documents `MustAsync` calling an external API). The rule is a choice of where a check lives; a library that allows a database call in a validator does not make it contract.

Sources:

- Mark Seemann, [Validation and business rules](https://blog.ploeh.dk/2023/06/26/validation-and-business-rules/) (2023): "Validation is a pure function that decides whether data is acceptable"; a check that needs the system's state is a business rule.
- Mark Seemann, [Validating or verifying emails](https://blog.ploeh.dk/2023/07/03/validating-or-verifying-emails/) (2023): e-mail uniqueness "involves an impure action", so it is a business rule, and the database constraint is what enforces it.
- Vladimir Khorikov, [When to validate commands in CQRS?](https://enterprisecraftsmanship.com/posts/validate-commands-cqrs/) (2019): "complex validations (such as checking for student's email uniqueness) should still be done in the command handlers"; and [Always-Valid Domain Model](https://enterprisecraftsmanship.com/posts/always-valid-domain-model/) (2021), section "Simple vs complex validations".
- Microsoft, [Design validations in the domain model layer](https://learn.microsoft.com/en-us/dotnet/architecture/microservices/microservice-ddd-cqrs-patterns/domain-model-layer-validations), "Two-step validation": field-level validation on command DTOs, domain-level validation inside the domain.
- Oren Eini, [Input Validation vs. Business Rules Validation](https://ayende.com/blog/2278/input-validation-vs-business-rules-validation) (2007): input validation is required fields and relations between fields; a business rule is "a definition of a state in the system that requires an action".

## Reviewing

A validator that reaches state is a finding on the diff, at the line that reaches it: name the check, and say that it moves to the handler with the same field and message. The stack sections below list what reaching state looks like. A validator that already did this before the change is pre-existing and goes to a ticket, unless the change adds a rule to it.

## .NET

FluentValidation (`AbstractValidator<TRequest>`), data annotations and minimal API filters all validate the contract.

- **Contract rules:** `NotEmpty`, `NotNull`, `MaximumLength`, `Length`, `InclusiveBetween`, `GreaterThan`, `IsInEnum`, `Matches`, `EmailAddress`, `Must` with a lambda over the request's own properties, `When` on another property of the request. A missing value of a non-nullable number arrives as `0`, so `NotEmpty` on an id is contract.
- **Reaching state:** besides a localizer and a `TimeProvider`, the validator's constructor takes a `DbContext`, an `I…DbContext`, a repository, an HTTP client, a cache or the current user; a rule uses `MustAsync`, `CustomAsync` or `WhenAsync`; a `ValidationAttribute` resolves a service through `validationContext.GetService`.
- **In the handler:** load the record, and when it is missing or in the wrong state throw the exception type the validation pipeline already throws, with a failure on the request's property, so the API answers with the same 400 problem and the error under the same key:

  ```csharp
  bool branchExists = await _context.Branches.AnyAsync(b => b.Id == request.BranchId, cancellationToken);

  if (!branchExists)
  {
      throw new ValidationException(
          [new ValidationFailure(nameof(request.BranchId), _localizer["Selected branch does not exist."])]);
  }
  ```

  For uniqueness, the entity configuration has `HasIndex(...).IsUnique()`, and the handler catches the `DbUpdateException` that the index raises on `SaveChangesAsync` and throws the same `ValidationException` on the same property.

  When the handler uses the record, load it once (`FindAsync`, `SingleOrDefaultAsync`) and check the loaded value instead of a separate `AnyAsync`. An id from the route (`GET /orders/{id}`) that does not exist stays a 404, as the codebase already does it; this rule is about ids inside the request body.

## Adding a stack

A project on another stack (Java with Spring, Python with Django, Node) adds a section like `.NET` above, with the same three parts: which mechanism validates the contract and its typical rules, what reaching state looks like in it, and how the handler (service, view) reports a state check in the same error shape as that stack's validation. The rule and the reasons above stay as they are.
