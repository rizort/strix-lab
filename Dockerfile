FROM docker:28.5.1-cli@sha256:9190b0613792e658a7783cf14b2d5ace5941bb68ede7276922ea36ee457d76ad AS docker-cli
FROM python:3.12-slim-bookworm@sha256:44cf1793efa7c7a476bb0f2cff81443f4a072c90c1cb127e2924933daa3e8c64

# CLI version and sandbox image are updated together; see README.md.
COPY requirements.lock /tmp/requirements.lock
RUN pip install --no-cache-dir --requirement /tmp/requirements.lock \
    && rm /tmp/requirements.lock
COPY --from=docker-cli /usr/local/bin/docker /usr/local/bin/docker
COPY launcher.py /usr/local/bin/strix-launcher.py
WORKDIR /work
ENTRYPOINT ["python", "/usr/local/bin/strix-launcher.py"]
