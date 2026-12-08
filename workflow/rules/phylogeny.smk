# Part 1 Distance tree calculation
rule plink_distance:
    input:
        "results/variants/cohort.SNP.filtered.vcf.gz",
    output:
        matrix="results/tree/snps.mdist",
        ids="results/tree/snps.mdist.id",
    params:
        prefix="results/tree/snps",
    log:
        "logs/plink_distance/plink_distance.log"
    conda:
        "../envs/plink.yaml"
    shell:
        """
        plink --vcf {input} --vcf-filter --double-id --allow-extra-chr \
            --set-missing-var-ids @:# --biallelic-only strict \
            --distance square 1-ibs flat-missing \
            --out {params.prefix} > {log} 2>&1
        """

rule distance_matrix:
    input:
        matrix="results/tree/snps.mdist",
        ids="results/tree/snps.mdist.id",
    output:
        "results/tree/distance_matrix.phy",
    shell:
        """
        (wc -l < {input.ids}; paste <(cut -f2 {input.ids}) {input.matrix}) > {output}
        """

# Part 2 Maximum likelihood tree
rule low_coverage_mask:
    input:
        "results/mapped/{sample}.mdup.bam",
    output:
        "results/tree/masks/{sample}.lowcov.bed",
    params:
        min_depth=config.get("tree", {}).get("min_depth", 5),
    log:
        "logs/low_coverage_mask/{sample}.log"
    conda:
        "../envs/coverage.yaml"
    shell:
        # genomecov -bga: depth for every stretch of the genome, including depth 0
        # awk: keep the stretches where the depth (column 4) is below min_depth
        """
        (bedtools genomecov -ibam {input} -bga \
         | awk '$4 < {params.min_depth}' > {output}) 2> {log}