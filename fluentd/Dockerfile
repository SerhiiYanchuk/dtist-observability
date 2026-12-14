FROM fluent/fluentd:v1.20.1-debian-1.3

# Install the Elasticsearch output plugin (versions pinned for ES 8.x)
USER root
RUN gem install elasticsearch -v 8.19.3 --no-document \
 && gem install fluent-plugin-elasticsearch -v 5.4.4 --no-document \
 && gem sources --clear-all
USER fluent
