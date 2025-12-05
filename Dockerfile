FROM ubuntu:latest
LABEL authors="sophias"

ENTRYPOINT ["top", "-b"]