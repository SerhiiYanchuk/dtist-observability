# Multi-stage build: SDK image compiles the app, the small ASP.NET runtime image runs it
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY DtistApi.csproj .
RUN dotnet restore
COPY . .
RUN dotnet publish -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
# Non-root user from the base image; ports 5080 (API) and 9091 (metrics) need no root
USER $APP_UID
ENTRYPOINT ["dotnet", "DtistApi.dll"]
