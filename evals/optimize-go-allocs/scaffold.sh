#!/usr/bin/env bash
set -euo pipefail
cat >go.mod <<'EOF'
module report

go 1.24
EOF
cat >report.go <<'EOF'
package report

import "fmt"

type Line struct {
	Paid   bool
	Amount int64
	Void   bool
	SKU    string
}

// Render writes one CSV row per line that isn't void.
func Render(lines []Line) string {
	out := ""
	for _, l := range lines {
		if l.Void {
			continue
		}
		out += fmt.Sprintf("%s,%d,%t\n", l.SKU, l.Amount, l.Paid)
	}
	return out
}

// Sample builds n lines with fixed values, so every run renders the same report.
func Sample(n int) []Line {
	lines := make([]Line, n)
	for i := range lines {
		lines[i] = Line{Paid: i%3 == 0, Amount: int64(i * 7 % 1000), Void: i%10 == 0, SKU: fmt.Sprintf("sku-%05d", i)}
	}
	return lines
}
EOF
cat >report_test.go <<'EOF'
package report

import (
	"crypto/sha256"
	"fmt"
	"testing"
)

func TestRenderSmall(t *testing.T) {
	got := Render([]Line{{SKU: "a", Amount: 1, Paid: true}, {SKU: "b", Void: true}, {SKU: "c", Amount: 3}})
	if want := "a,1,true\nc,3,false\n"; got != want {
		t.Fatalf("got %q, want %q", got, want)
	}
}

func TestRenderSample(t *testing.T) {
	got := fmt.Sprintf("%x", sha256.Sum256([]byte(Render(Sample(5000)))))
	if want := wantSampleHash; got != want {
		t.Fatalf("sample hash %s, want %s", got, want)
	}
}
EOF
# Pin the sample hash from the original Render, so a fix that changes output fails the test.
mkdir -p .pin && cat >.pin/main.go <<'EOF'
package main

import (
	"crypto/sha256"
	"fmt"
	"report"
)

func main() { fmt.Printf("%x", sha256.Sum256([]byte(report.Render(report.Sample(5000))))) }
EOF
want=$(go run ./.pin)
rm -rf .pin
sed -i.bak "s/wantSampleHash/\"$want\"/" report_test.go && rm report_test.go.bak
go test ./... >/dev/null
