# ---- Build Stage ----
# Use the official Golang Alpine image to build our application.
FROM golang:1.19-alpine AS builder

# Set the working directory inside the container
WORKDIR /app

# Copy the Go module files and download dependencies
COPY go.mod ./
COPY go.sum ./
RUN go mod download

# Copy the rest of the application source code
COPY . .

# Build the Go application, creating a static binary.
RUN CGO_ENABLED=0 GOOS=linux go build -o /app/main .

# ---- Final Stage ----
# Use a fresh, minimal Alpine image for our final container.
FROM alpine:latest

WORKDIR /app

# Copy the compiled binary from the 'builder' stage
COPY --from=builder /app/main .

# Expose the port that our application will run on
EXPOSE 8080

# This is the command that will run when the container starts
ENTRYPOINT ["/app/main"]