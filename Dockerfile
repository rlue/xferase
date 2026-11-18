# syntax = docker/dockerfile:1.1-experimental
FROM ruby:3.4-alpine
MAINTAINER Ryan Lue <hello@ryanlue.com>

ARG VERSION
RUN [ -z "$VERSION" ] && echo "ERROR: --build-arg VERSION=<version> required"

RUN apk add --no-cache --update \
    build-base \
    exiftool \
    imagemagick \
    imagemagick-heic \
    ffmpeg \
    mediainfo \
    optipng \
    tzdata

RUN gem install xferase --version "$VERSION"

ENTRYPOINT xferase --inbox "$INBOX" --library "$LIBRARY" --library-web "$LIBRARY_WEB"
