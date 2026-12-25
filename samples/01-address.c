/* socket_address.c — validate and format an IPv4/IPv6 address */
#include <arpa/inet.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define ADDRESS_CAPACITY INET6_ADDRSTRLEN
#define MAX_RECORDS 32

typedef struct {
    int family;
    union {
        struct in_addr v4;
        struct in6_addr v6;
    } address;
    uint16_t port;
} Endpoint;

typedef struct {
    Endpoint items[MAX_RECORDS];
    size_t size;
} AddressBook;

static bool parse_port(const char *text, uint16_t *port)
{
    char *end = NULL;
    unsigned long value;

    if (!text || !*text || text[0] == '-')
        return false;

    value = strtoul(text, &end, 10);

    if (*end != '\0' || value > UINT16_MAX)
        return false;

    *port = (uint16_t)value;
    return true;
}

static bool parse_address(const char *host, Endpoint *result)
{
    memset(result, 0, sizeof(*result));

    if (inet_pton(AF_INET, host, &result->address.v4) == 1) {
        result->family = AF_INET;
        return true;
    }

    if (inet_pton(AF_INET6, host, &result->address.v6) == 1) {
        result->family = AF_INET6;
        return true;
    }

    return false;
}

static bool format_address(const Endpoint *endpoint,
                           char *buffer, size_t capacity)
{
    char host[ADDRESS_CAPACITY];
    const void *address;
    int written;

    if (endpoint->family == AF_INET) {
        address = &endpoint->address.v4;
    } else if (endpoint->family == AF_INET6) {
        address = &endpoint->address.v6;
    } else {
        return false;
    }

    if (!inet_ntop(endpoint->family, address, host, sizeof(host)))
        return false;

    if (endpoint->family == AF_INET6) {
        written = snprintf(buffer, capacity, "[%s]:%u",
                           host, (unsigned)endpoint->port);
    } else {
        written = snprintf(buffer, capacity, "%s:%u",
                           host, (unsigned)endpoint->port);
    }

    return written >= 0 && (size_t)written < capacity;
}

static bool same_endpoint(const Endpoint *a, const Endpoint *b)
{
    if (a->family != b->family || a->port != b->port)
        return false;

    if (a->family == AF_INET)
        return a->address.v4.s_addr == b->address.v4.s_addr;

    return memcmp(&a->address.v6, &b->address.v6,
                  sizeof(struct in6_addr)) == 0;
}

static bool book_insert(AddressBook *book, Endpoint endpoint)
{
    for (size_t i = 0; i < book->size; ++i) {
        if (same_endpoint(&book->items[i], &endpoint))
            return true;
    }

    if (book->size >= MAX_RECORDS)
        return false;

    book->items[book->size++] = endpoint;
    return true;
}

static void book_print(const AddressBook *book)
{
    char buffer[ADDRESS_CAPACITY + 16];

    for (size_t i = 0; i < book->size; ++i) {
        if (format_address(&book->items[i], buffer, sizeof(buffer)))
            printf("%02zu  %s\n", i + 1, buffer);
    }
}

int main(int argc, char **argv)
{
    AddressBook book = {0};
    Endpoint endpoint;

    if (argc < 3 || argc % 2 == 0) {
        fprintf(stderr, "usage: %s HOST PORT [HOST PORT ...]\n", argv[0]);
        return EXIT_FAILURE;
    }

    for (int i = 1; i < argc; i += 2) {
        if (!parse_address(argv[i], &endpoint) ||
            !parse_port(argv[i + 1], &endpoint.port)) {
            fprintf(stderr, "invalid endpoint: %s %s\n",
                    argv[i], argv[i + 1]);
            return EXIT_FAILURE;
        }

        if (!book_insert(&book, endpoint)) {
            fprintf(stderr, "address book is full\n");
            return EXIT_FAILURE;
        }
    }

    book_print(&book);
    return EXIT_SUCCESS;
}
