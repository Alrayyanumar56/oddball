# Build from the repository root (the image needs both api/ and content/):
#   docker build -f api/Dockerfile -t party-games-api .
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY api/src/PartyGames.Api/PartyGames.Api.csproj api/src/PartyGames.Api/
RUN dotnet restore api/src/PartyGames.Api/PartyGames.Api.csproj
COPY api/src/PartyGames.Api/ api/src/PartyGames.Api/
RUN dotnet publish api/src/PartyGames.Api/PartyGames.Api.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app/publish .
COPY content/packs ./content
ENV Content__Path=/app/content \
    ASPNETCORE_ENVIRONMENT=Production
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "PartyGames.Api.dll"]
