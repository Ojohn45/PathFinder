# PathFinder in a small container.
# Build:  docker build -t pathfinder .
# Run:    docker run -d --name pathfinder -p 8080:8080 \
#           --env-file .env -v pathfinder-data:/app/storage pathfinder

FROM golang:1.26-alpine AS build
WORKDIR /src

COPY go.mod go.sum ./
# A go.sum that is missing an entry fails "go mod download" with a plain
# status 1. Falling back to tidy repairs it instead of failing the deploy.
RUN go mod download || go mod tidy

COPY . .

# Say exactly which file is absent. Without this the compiler prints a wall of
# "undefined" errors and the real cause (a file that never got pushed) is lost.
RUN for f in main.go avatar.go db.go pg.go auth.go content.go data.go \
             templates/avatar-studio.html templates/profile.html \
             templates/profile-edit.html templates/landingbody.html \
             templates/partials.html static/style.css; do \
        [ -f "$f" ] || { echo ""; echo "MISSING FILE IN REPO: $f"; echo ""; exit 1; }; \
    done

RUN CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /out/pathfinder .

FROM alpine:3.20
# su-exec lets the entrypoint fix ownership of the mounted data disk, then drop
# from root to the app user. A host-mounted volume arrives owned by root, so a
# plain USER app image could not write users.json on Render or Docker.
RUN apk add --no-cache su-exec && adduser -D -u 10001 app
WORKDIR /app
COPY --from=build /out/pathfinder ./pathfinder
COPY templates ./templates
COPY static ./static
RUN mkdir -p /app/storage && chown -R app:app /app
ENV PORT=8080
EXPOSE 8080
VOLUME ["/app/storage"]
CMD ["sh", "-c", "chown -R app:app /app/storage 2>/dev/null || true; exec su-exec app ./pathfinder"]
