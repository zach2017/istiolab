FROM python:3.13-slim
WORKDIR /srv
COPY server.py index.html ./
USER 10001:10001
EXPOSE 8080
CMD ["python","-u","server.py"]
ARG EDITION=blue
ENV EDITION=$EDITION
