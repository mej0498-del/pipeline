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