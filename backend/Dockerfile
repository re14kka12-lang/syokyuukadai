# 開発用のイメージ
FROM ruby:4.0

RUN apt-get update -qq && apt-get install -y --no-install-recommends default-libmysqlclient-dev

WORKDIR /app
COPY Gemfile Gemfile.lock* ./
RUN bundle install

EXPOSE 3001
