# ForgeAI: .NET API + built dashboard + Claude Code CLI (research and prototype builds) in one image.
FROM node:22-alpine AS dashboard
WORKDIR /src
COPY dashboard/package*.json ./
RUN npm ci
COPY dashboard/ .
RUN npm run build

FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src
COPY . .
RUN dotnet publish ForgeAI.Api/ForgeAI.Api.csproj -c Release -o /out

FROM mcr.microsoft.com/dotnet/aspnet:9.0
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates gnupg git \
 && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
 && apt-get install -y --no-install-recommends nodejs \
 && npm install -g @anthropic-ai/claude-code@2.1.101 && npm cache clean --force \
 && apt-get purge -y gnupg && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /out .
COPY --from=dashboard /src/dist ./dashboard
# Prototypes and research output live on a volume (/data) on the box.
RUN mkdir -p /data && chown app /data
ENV ASPNETCORE_URLS=http://+:5050 Kestrel__Endpoints__Http__Url=http://0.0.0.0:5050 DOTNET_PRINT_TELEMETRY_MESSAGE=false \
    Pipeline__DashboardPath=/app/dashboard Pipeline__PrototypesBasePath=/data/prototypes Pipeline__ResearchBasePath=/data/research \
    HOME=/home/app
USER app
EXPOSE 5050
ENTRYPOINT ["dotnet", "ForgeAI.Api.dll"]
