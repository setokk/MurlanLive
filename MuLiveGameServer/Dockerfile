# Build stage
FROM maven:3.10-eclipse-temurin-25 AS build
LABEL authors="setokk"

COPY src /mulive-game-server/src
COPY pom.xml /mulive-game-server

RUN mvn -f /mulive-game-server/pom.xml package -DskipTests

# Package stage
FROM eclipse-temurin:25-noble
COPY --from=build /mulive-game-server/target/live-1.0.jar mulive-game-server.jar

EXPOSE 45600

COPY ../wait-for-it.sh .
RUN chmod +x ./wait-for-it.sh
ENTRYPOINT ["./wait-for-it.sh", "umserver:8080", "--", "sh", "-c", "java -Dlog4j.configurationFile=log4j2-${PROFILE}.xml -jar mulive-game-server.jar"]