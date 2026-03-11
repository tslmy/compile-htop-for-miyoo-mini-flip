download-ncurses:
    curl -L -o ncurses.tar.gz https://ftp.gnu.org/gnu/ncurses/ncurses-6.4.tar.gz
    tar -xzf ncurses.tar.gz
    rm ncurses.tar.gz

compile-ncurses: download-ncurses
    docker build -f Dockerfile.ncurses -t build-ncurses-for-mmf:v1 .
    docker run --rm -v "$(pwd)/output-ncurses:/build/ncurses-arm-install" build-ncurses-for-mmf:v1

test-ncurses: compile-ncurses
    docker run --rm --platform linux/arm/v7 \
        -v "$(pwd)/output-ncurses:/ncurses:ro" \
        -v "$(pwd)/test-ncurses.c:/test/test.c:ro" \
        -v "$(pwd)/test-ncurses.sh:/test/run.sh:ro" \
        ubuntu:22.04 bash /test/run.sh

download-htop:
    curl -L -o htop.tar.gz https://github.com/htop-dev/htop/archive/refs/tags/3.3.0.tar.gz
    tar -xzf htop.tar.gz
    rm htop.tar.gz

compile-htop: download-htop compile-ncurses
    docker build -f Dockerfile.htop -t build-htop-for-mmf:v1 .
    docker run --rm -v "$(pwd)/output-htop:/build/htop-arm-install" build-htop-for-mmf:v1

test-htop: compile-htop
    docker run -it --rm --platform linux/arm/v7 \
        -v "$(pwd)/output-htop:/htop:ro" \
        -e TERM=linux \
        ubuntu:22.04 /htop/bin/htop
