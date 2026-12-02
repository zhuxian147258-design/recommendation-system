# 与课程环境一致：Flink 1.18.1。
# 不用 1.20.1：该版本的 SQL Client 有 FLINK-37222（StatementSet + Python UDF 时
# 抛 "belongs to a different planner"），官方在 2.1.0 才修复。
FROM flink:1.18.1-scala_2.12-java17
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3 python3-pip curl && rm -rf /var/lib/apt/lists/*
# 本机网络对 files.pythonhosted.org 不稳定，构建时走清华镜像并放宽重试/超时
RUN pip3 install --no-cache-dir --retries 10 --timeout 180 \
    -i https://pypi.tuna.tsinghua.edu.cn/simple \
    apache-flink==1.18.1
RUN curl -fSL --retry 3 https://repo.maven.apache.org/maven2/org/apache/flink/flink-sql-connector-kafka/3.1.0-1.18/flink-sql-connector-kafka-3.1.0-1.18.jar -o /opt/flink/lib/flink-sql-connector-kafka.jar \
 && curl -fSL --retry 3 https://repo.maven.apache.org/maven2/org/apache/flink/flink-connector-jdbc/3.1.2-1.18/flink-connector-jdbc-3.1.2-1.18.jar -o /opt/flink/lib/flink-connector-jdbc.jar \
 && curl -fSL --retry 3 https://repo.maven.apache.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar -o /opt/flink/lib/mysql-connector-j.jar
RUN mkdir -p /opt/flink/checkpoints && chown -R flink:flink /opt/flink/checkpoints
ENV PYTHONPATH=/opt/flink/jobs
ENV PYFLINK_CLIENT_EXECUTABLE=python3
ENV PYFLINK_PYTHON=python3
USER flink
