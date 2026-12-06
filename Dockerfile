FROM docker:28.5.1-cli AS docker-cli
FROM python:3.12-slim-bookworm

# CLI version and sandbox image are updated together; see README.md.
RUN pip install --no-cache-dir 'strix-agent==1.8.0'
COPY --from=docker-cli /usr/local/bin/docker /usr/local/bin/docker
COPY launcher.py /usr/local/bin/strix-launcher.py
WORKDIR /work
ENTRYPOINT ["python", "/usr/local/bin/strix-launcher.py"]
