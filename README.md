# User Registry API

A simple REST API built with **Spring Boot** that registers and lists users. Data is stored in a local CSV-style text file. This project was built as a learning exercise to understand Spring Boot fundamentals, REST APIs, and basic security hardening.

---

## Features

- `GET /getUsers` — List all registered users
- `GET /addUser/{name}` — Register or look up a user by name
- Lightweight file-based storage (`target/text.txt`)
- Input validation: rejects newlines, commas, formula characters, and names over 20 characters
- Thread-safe writes via `synchronized`

---

## Tech Stack

| Layer    | Technology        |
|----------|-------------------|
| Language | Java 17           |
| Framework| Spring Boot 4.0.6 |
| Build    | Maven (wrapper)   |
| Storage  | Flat text file    |

---

## Getting Started

### Prerequisites

- Java 17+
- Maven (or use the included `./mvnw` wrapper)

### Run the app

```bash
./mvnw spring-boot:run
```

The server starts on `http://localhost:8080`.

### Test the endpoints

```bash
# Add a user
curl http://localhost:8080/addUser/Alice

# List all users
curl http://localhost:8080/getUsers
```

---

## Security

This project originally contained several common beginner vulnerabilities that were identified and fixed during a security audit:

| Vulnerability | Fix |
|---------------|-----|
| Null/empty string caused crash | Early return check |
| Newline injection (`%0A`, `%0D`) | Rejected with `"\n"` / `"\r"` check |
| CSV formula injection (`=`, `+`, `-`, `@`) | Blocked when present as first character |
| Comma splitting (CSV corruption) | Rejected with `","` check |
| Race condition on file writes | `synchronized` keyword |
| Shared mutable state | Changed `UUID id` from field to local variable |
| Error message leaking internals | Generic user-facing message |

A test script `security_test.sh` validates all of the above. Run it with:

```bash
./security_test.sh
```

---

## Project Structure

```
src/main/java/com/learm/first/
├── Controller/
│   └── UsersController.java   # REST endpoints
├── Services/
│   └── Services.java           # Business logic + file I/O
└── FirstApplication.java       # Spring Boot entry point
```

---

## What I Learned

- How Spring Boot maps HTTP requests to Java methods with `@RestController` and `@GetMapping`
- Reading and writing files with `FileReader` / `FileWriter` / `PrintWriter`
- Why shared mutable state on a singleton bean is dangerous
- How CSV injection works and why you should never trust user input
- The importance of `synchronized` when multiple threads access the same file

---

## License

MIT
