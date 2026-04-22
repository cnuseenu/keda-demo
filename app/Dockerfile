FROM eclipse-temurin:17-jre
WORKDIR /app
COPY target/hello-keda-demo-0.0.1-SNAPSHOT.jar app.jar
EXPOSE 8080
ENTRYPOINT ["java", \
  "-XX:+UseContainerSupport", \
  "-XX:ActiveProcessorCount=1", \
  "-XX:MaxRAMPercentage=70.0", \
  "-XX:InitialRAMPercentage=30.0", \
  "-XX:+UseSerialGC", \
  "-XX:TieredStopAtLevel=1", \
  "-Xss256k", \
  "-Djava.security.egd=file:/dev/./urandom", \
  "-jar", "/app/app.jar"]
