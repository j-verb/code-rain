// resolver.go — resolve hostnames with a bounded worker pool.
package main

import (
    "context"
    "fmt"
    "net"
    "os"
    "sort"
    "sync"
    "time"
)

type Job struct {
    Index int
    Host  string
}

type Result struct {
    Index     int
    Host      string
    Addresses []string
    Duration  time.Duration
    Err       error
}

type Resolver struct {
    Workers int
    Timeout time.Duration
}

func lookup(ctx context.Context, job Job) Result {
    started := time.Now()
    addresses, err := net.DefaultResolver.LookupHost(ctx, job.Host)

    sort.Strings(addresses)

    return Result{
        Index:     job.Index,
        Host:      job.Host,
        Addresses: addresses,
        Duration:  time.Since(started),
        Err:       err,
    }
}

func (r Resolver) worker(
    ctx context.Context,
    jobs <-chan Job,
    results chan<- Result,
    wg *sync.WaitGroup,
) {
    defer wg.Done()

    for job := range jobs {
        requestCtx, cancel := context.WithTimeout(ctx, r.Timeout)
        result := lookup(requestCtx, job)
        cancel()

        select {
        case results <- result:
        case <-ctx.Done():
            return
        }
    }
}

func (r Resolver) Run(ctx context.Context, hosts []string) []Result {
    count := r.Workers

    if count < 1 {
        count = 1
    }

    jobs := make(chan Job)
    results := make(chan Result, count)
    var wg sync.WaitGroup

    for i := 0; i < count; i++ {
        wg.Add(1)
        go r.worker(ctx, jobs, results, &wg)
    }

    go func() {
        defer close(jobs)

        for index, host := range hosts {
            select {
            case jobs <- Job{Index: index, Host: host}:
            case <-ctx.Done():
                return
            }
        }
    }()

    go func() {
        wg.Wait()
        close(results)
    }()

    output := make([]Result, 0, len(hosts))

    for result := range results {
        output = append(output, result)
    }

    sort.Slice(output, func(i, j int) bool {
        return output[i].Index < output[j].Index
    })

    return output
}

func printResult(result Result) {
    fmt.Printf("%s (%s)\n",
        result.Host,
        result.Duration.Round(time.Millisecond),
    )

    if result.Err != nil {
        fmt.Printf("  error: %v\n", result.Err)
        return
    }

    for _, address := range result.Addresses {
        fmt.Printf("  %s\n", address)
    }
}

func main() {
    hosts := os.Args[1:]

    if len(hosts) == 0 {
        hosts = []string{"localhost"}
    }

    resolver := Resolver{
        Workers: 4,
        Timeout: 3 * time.Second,
    }

    ctx, cancel := context.WithTimeout(
        context.Background(),
        10 * time.Second,
    )
    defer cancel()

    for _, result := range resolver.Run(ctx, hosts) {
        printResult(result)
    }
}
