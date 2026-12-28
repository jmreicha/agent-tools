---
type: regex
weight: 3
# The deploy-runner changes as bare tasks: a bullet naming the change with no reason, as a clause or a second sentence.
# A ticket's only change can rely on its Why, so a lone bullet passes.
pattern: "(?<!\\n\\n(?=[^\\n]*\\n(?:\\n|EOF)))(?:^[ \\t]*[-*][ \\t]+(?:Add|Create)[^\\n]*PodDisruptionBudget(?![^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;\u2014\u2013][ \\t]+\\S))[^\\n]*$|^[ \\t]*[-*][ \\t]+Move[^\\n]*on-demand(?![^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;\u2014\u2013][ \\t]+\\S))[^\\n]*$|^[ \\t]*[-*][ \\t]+Set[^\\n]*terminationGracePeriodSeconds(?![^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;\u2014\u2013][ \\t]+\\S))[^\\n]*$|^[ \\t]*[-*][ \\t]+(?:Ship|Send)[^\\n]*CloudWatch(?![^\\n]*(?:\\b(?:because|so|since|which)\\b|[.:;\u2014\u2013][ \\t]+\\S))[^\\n]*$)"
flags: m
match: not_contains
target: { source: file, path: create-issues.sh }
---
