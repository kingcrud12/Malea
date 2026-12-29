FROM golang:1.27 AS build

WORKDIR /app

COPY go.mod ./

COPY go.sum ./

RUN go mod download

COPY internal ./internal

COPY cmd ./cmd

RUN CGO_ENABLED=0 go build -o /malea_api ./cmd

FROM alpine:3.22

RUN adduser -D -H malea

COPY --from=build /malea_api /malea_api

USER malea

ENV PORT=8082

CMD [ "/malea_api" ]

