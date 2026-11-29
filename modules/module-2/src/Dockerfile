FROM php:8.3-apache

RUN apt-get update && apt-get install -y \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    default-mysql-client \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install gd pdo pdo_mysql mysqli

COPY src/ /var/www/html/
COPY script/startup.sh /startup.sh
RUN chmod +x /startup.sh
RUN mkdir -p /var/www/html/admin/uploads
RUN chown -R www-data:www-data /var/www/html/admin/uploads
RUN chmod -R 777 /var/www/html/admin/uploads

EXPOSE 80
ENTRYPOINT ["/startup.sh"]
