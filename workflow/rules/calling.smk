rule haplotypecaller:
    input:
        bam="results/mapped/{sample}.mdup.bam",
        bai="results/mapped/{sample}.mdup.bam.bai",
        ref=config["reference"],
        fai=config["reference"] + ".fai",
        dct=os.path.splitext(config["reference"])[0] + ".dict",
    output:
        "results/variants/{sample}.g.vcf.gz",
    params:
        mem_gb=config["gatk"]["mem_gb"],
        ploidy=config["gatk"]["ploidy"],
    log:
        "logs/haplotypecaller/{sample}.log"
    conda:
        "../envs/gatk.yaml"
    shell:
        """
        gatk --java-options "-Xmx{params.mem_gb}g" HaplotypeCaller \
            -R {input.ref} -I {input.bam} -O {output} \
            -ERC GVCF -ploidy {params.ploidy} > {log} 2>&1
        """

rule combine_gvcfs:
    input:
        gvcfs=expand("results/variants/{sample}.g.vcf.gz", sample=SAMPLES),
        ref=config["reference"],
        fai=config["reference"] + ".fai",
        dct=os.path.splitext(config["reference"])[0] + ".dict",
    output:
        "results/variants/cohort.g.vcf.gz",
    params:
        mem_gb=config["gatk"]["mem_gb"],
        gvcfs=lambda wildcards, input: " ".join(f"-V {f}" for f in input.gvcfs),
    log:
        "logs/combine_gvcfs/combine_gvcfs.log"
    conda:
        "../envs/gatk.yaml"
    shell:
        """
        gatk --java-options "-Xmx{params.mem_gb}g" CombineGVCFs \
            -R {input.ref} {params.gvcfs} -O {output} > {log} 2>&1
        """

rule genotype_gvcfs:
    input:
        gvcf="results/variants/cohort.g.vcf.gz",
        ref=config["reference"],
        fai=config["reference"] + ".fai",
        dct=os.path.splitext(config["reference"])[0] + ".dict",
    output:
        "results/variants/cohort.vcf.gz",
    params:
        mem_gb=config["gatk"]["mem_gb"],
    log:
        "logs/genotype_gvcfs/genotype_gvcfs.log"
    conda:
        "../envs/gatk.yaml"
    shell:
        """
        gatk --java-options "-Xmx{params.mem_gb}g" GenotypeGVCFs \
            -R {input.ref} -V {input.gvcf} -O {output} > {log} 2>&1
        """

rule select_variants:
    input:
        vcf="results/variants/cohort.vcf.gz",
        ref=config["reference"],
    output:
        "results/variants/cohort.{vartype}.raw.vcf.gz",
    wildcard_constraints:
        vartype="SNP|INDEL",
    params:
        mem_gb=config["gatk"]["mem_gb"],
    log:
        "logs/select_variants/{vartype}.log"
    conda:
        "../envs/gatk.yaml"
    shell:
        """
        gatk --java-options "-Xmx{params.mem_gb}g" SelectVariants \
            -R {input.ref} -V {input.vcf} --select-type-to-include {wildcards.vartype} \
            -O {output} > {log} 2>&1
        """


def filter_args(wildcards):
    """Turn the filters in config.yaml into --filter-name/--filter-expression pairs."""
    filters = config["filters"][wildcards.vartype]
    return " ".join(
        f'--filter-name "{name}" --filter-expression "{expr}"'
        for name, expr in filters.items()
    )


rule filter_variants:
    input:
        vcf="results/variants/cohort.{vartype}.raw.vcf.gz",
        ref=config["reference"],
    output:
        "results/variants/cohort.{vartype}.filtered.vcf.gz",
    wildcard_constraints:
        vartype="SNP|INDEL",
    params:
        mem_gb=config["gatk"]["mem_gb"],
        filters=filter_args,
    log:
        "logs/filter_variants/{vartype}.log"
    conda:
        "../envs/gatk.yaml"
    shell:
        """
        gatk --java-options "-Xmx{params.mem_gb}g" VariantFiltration \
            -R {input.ref} -V {input.vcf} {params.filters} \
            -O {output} > {log} 2>&1
        """