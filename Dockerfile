# Build stage
FROM golang:1.26.1 AS builder

# Re-declare after FROM so buildx injects the correct values
ARG TARGETOS=linux
ARG TARGETARCH=arm64

WORKDIR /workspace

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN GIT_VERSION=$(git describe --tags --always 2>/dev/null | cut -d"v" -f2 || echo "dev") && \
    GOOS=${TARGETOS} GOARCH=${TARGETARCH} CGO_ENABLED=0 \
    go build \
      -ldflags="-X=sigs.k8s.io/karpenter/pkg/operator.Version=${GIT_VERSION} -w -s" \
      -o karpenter \
      ./cmd/controller/...

# Runtime stage
FROM public.ecr.aws/eks-distro-build-tooling/eks-distro-minimal-base

COPY --from=builder /workspace/karpenter /karpenter

USER 65532:65532

ENTRYPOINT ["/karpenter"]
