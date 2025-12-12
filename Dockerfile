FROM ubuntu:noble-20251013

WORKDIR /app

RUN apt-get update \
  && apt-get -y --no-install-recommends install \
    coreutils=9.4-3ubuntu6.1 \
    file=1:5.45-3build1 \
    mpack=1.6-18 \
    socat=1.8.0.0-4build3 \
    unzip=6.0-28ubuntu4.1 \
    binutils=2.42-4ubuntu2.8 \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/*

COPY shunz.sh ./
COPY entrypoint.sh ./

RUN chmod +x shunz.sh entrypoint.sh

ENV MAX_REQUEST_SIZE=10485760
ENV MAX_FILE_SIZE_FOR_DATA=1048576
ENV TEMP_DIR=/tmp/shunz_XXXXXX

EXPOSE 8080

CMD ["./entrypoint.sh"]
ARG []
