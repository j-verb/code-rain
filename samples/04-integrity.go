// integrity.go — calculate SHA-256 digests and compare manifests.
package main

import (
    "bufio"
    "crypto/sha256"
    "encoding/hex"
    "fmt"
    "io"
    "os"
    "path/filepath"
    "sort"
    "strings"
)

type Record struct {
    Path   string
    Digest string
    Size   int64
}

func checksum(path string) (Record, error) {
    file, err := os.Open(path)
    if err != nil {
        return Record{}, err
    }
    defer file.Close()

    hash := sha256.New()
    size, err := io.Copy(hash, file)
    if err != nil {
        return Record{}, err
    }

    return Record{
        Path:   filepath.Clean(path),
        Digest: hex.EncodeToString(hash.Sum(nil)),
        Size:   size,
    }, nil
}

func collect(root string) ([]Record, error) {
    var records []Record

    err := filepath.WalkDir(root,
        func(path string, entry os.DirEntry, err error) error {
            if err != nil {
                return err
            }

            if !entry.Type().IsRegular() {
                return nil
            }

            record, err := checksum(path)
            if err != nil {
                return err
            }

            relative, err := filepath.Rel(root, path)
            if err != nil {
                return err
            }

            record.Path = relative
            records = append(records, record)
            return nil
        },
    )

    sort.Slice(records, func(i, j int) bool {
        return records[i].Path < records[j].Path
    })

    return records, err
}

func loadManifest(reader io.Reader) (map[string]string, error) {
    manifest := make(map[string]string)
    scanner := bufio.NewScanner(reader)

    for scanner.Scan() {
        digest, path, ok := strings.Cut(scanner.Text(), "\t")
        if !ok || path == "" {
            return nil, fmt.Errorf("invalid manifest record")
        }

        decoded, err := hex.DecodeString(digest)
        if err != nil || len(decoded) != sha256.Size {
            return nil, fmt.Errorf("invalid digest for %s", path)
        }

        manifest[path] = strings.ToLower(digest)
    }

    return manifest, scanner.Err()
}

func compare(records []Record, expected map[string]string) bool {
    clean := true
    seen := make(map[string]bool)

    for _, record := range records {
        digest, exists := expected[record.Path]
        seen[record.Path] = true

        switch {
        case !exists:
            fmt.Printf("ADDED    %s\n", record.Path)
            clean = false
        case digest != record.Digest:
            fmt.Printf("CHANGED  %s\n", record.Path)
            clean = false
        default:
            fmt.Printf("OK       %s\n", record.Path)
        }
    }

    for path := range expected {
        if !seen[path] {
            fmt.Printf("MISSING  %s\n", path)
            clean = false
        }
    }

    return clean
}

func main() {
    if len(os.Args) < 2 || len(os.Args) > 3 {
        fmt.Fprintln(os.Stderr, "usage: integrity ROOT [MANIFEST]")
        os.Exit(2)
    }

    records, err := collect(os.Args[1])
    if err != nil {
        fmt.Fprintln(os.Stderr, err)
        os.Exit(1)
    }

    if len(os.Args) == 2 {
        for _, record := range records {
            fmt.Printf("%s\t%s\n", record.Digest, record.Path)
        }
        return
    }

    file, err := os.Open(os.Args[2])
    if err != nil {
        fmt.Fprintln(os.Stderr, err)
        os.Exit(1)
    }
    defer file.Close()

    expected, err := loadManifest(file)
    if err != nil {
        fmt.Fprintln(os.Stderr, err)
        os.Exit(1)
    }

    if !compare(records, expected) {
        os.Exit(1)
    }
}
