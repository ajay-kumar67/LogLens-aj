# Build stage
FROM maven:3.9.16-eclipse-temurin-17 AS build
WORKDIR /app
COPY pom.xml ./pom.xml
COPY loglens-backend/pom.xml ./loglens-backend/pom.xml
COPY loglens-backend/src ./loglens-backend/src
RUN mvn -B -pl loglens-backend -am package

# Runtime stage
FROM eclipse-temurin:17-jdk-alpine
WORKDIR /app

RUN addgroup -S spring && adduser -S spring -G spring
USER spring:spring
COPY --from=build /app/loglens-backend/target/loglens-backend-1.0.0-SNAPSHOT.jar app.jar
EXPOSE 8080
# JVM optimizations for Render.com free tier (512MB RAM limit)
# Aggressive memory reduction settings:
# - MaxRAMPercentage=50: Use only 50% of RAM for heap (~256MB)
# - UseSerialGC: Lower memory overhead than G1GC for small heaps
# - MaxMetaspaceSize: Limit metaspace to prevent growth
# - ReservedCodeCacheSize: Limit JIT code cache
# - Xss256k: Reduce thread stack size
# - ExitOnOutOfMemoryError: an OOM inside a Kafka listener stops that listener container
#   while HTTP keeps answering (a zombie: uploads stay CREATED). Exiting lets the platform
#   restart the process and Kafka redeliver the uncommitted record.
ENTRYPOINT ["java", \
    "-XX:+UseContainerSupport", \
    "-XX:+ExitOnOutOfMemoryError", \
    "-XX:MaxRAMPercentage=50.0", \
    "-XX:+UseSerialGC", \
    "-XX:MaxMetaspaceSize=128m", \
    "-XX:ReservedCodeCacheSize=64m", \
    "-Xss256k", \
    "-Djava.security.egd=file:/dev/./urandom", \
    "-jar", "app.jar"]

