from snakemake.io import report

# from workflow.Snakefile import phyc_file_mgr

rule run_phyclone:
    input:
        data_file=rules.correct_input.output.corrected,
        clusters_file=rules.write_results_pyclone_vi.output.clusters_file,
    output:
        trace=phyc_file_mgr.trace_file,
    params:
        burnin=phyc_file_mgr.prog_config["burnin"],
        density=phyc_file_mgr.prog_config["density"],
        num_iters=phyc_file_mgr.prog_config["num_iters"],
        proposal=phyc_file_mgr.prog_config["proposal"],
        print=phyc_file_mgr.prog_config["print_freq"],
        seed=phyc_file_mgr.get_seed(),
        time=phyc_file_mgr.prog_config.get("time", ""),
        grid_size=phyc_file_mgr.prog_config["grid_size"],
        num_particles=phyc_file_mgr.prog_config["num_particles"],
        precision=phyc_file_mgr.prog_config["precision"],
        concentration_value=phyc_file_mgr.prog_config["concentration_value"],
        outlier_opts=phyc_file_mgr.get_outlier_options(),
    benchmark:
        phyc_file_mgr.prog_benchmarks_dir.joinpath("run_phyclone.benchmark.txt")
    log:
        phyc_file_mgr.prog_log_dir.joinpath("run_phyclone.log"),
    conda:
        "../envs/phyclone.yaml"
    threads: phyc_file_mgr.prog_config.get("num_chains", 1)
    group:
        "PhyClone-Run"
    shell:
        """
        (phyclone run \
        -i {input.data_file} \
        --cluster-file {input.clusters_file} \
        --out-file {output.trace} \
        --burnin {params.burnin} \
        --density {params.density} \
        --num-iters {params.num_iters} \
        --proposal {params.proposal} \
        {params.outlier_opts} \
        --grid-size {params.grid_size} \
        --print-freq {params.print} \
        {params.seed} \
        --num-chains {threads} \
        --num-particles {params.num_particles} \
        --precision {params.precision} \
        --concentration-value {params.concentration_value} \
        {params.time}) >{log} 2>&1
        """


rule write_map_results_phyclone:
    input:
        trace=rules.run_phyclone.output.trace,
    output:
        results_table=report(
            phyc_file_mgr.table_file,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Results table"},
        ),
        newick_file=report(
            phyc_file_mgr.tree_newick_file,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Newick tree"},
        ),
        sample_prevalence_table=report(
            phyc_file_mgr.sample_prev_table,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Sample prevalence table"},
            ),
    benchmark:
        phyc_file_mgr.prog_benchmarks_dir.joinpath("write_{output_type}_results_phyclone.benchmark.txt")
    log:
        phyc_file_mgr.prog_log_dir.joinpath("write_{output_type}_results_phyclone.log")
    conda:
        "../envs/phyclone.yaml"
    wildcard_constraints:
        output_type=phyc_file_mgr.map_name
    params:
        map_type=phyc_file_mgr.output_props.get("map", {}).get("map_type", "joint-likelihood"),
    group:
        "PhyClone-Write-Output"
    shell:
        """
        (phyclone map -i {input.trace} \
        -o {output.results_table} \
        -t {output.newick_file} \
        -s {output.sample_prevalence_table} \
        --map-type {params.map_type}) >{log} 2>&1
        """


rule write_consensus_results_phyclone:
    input:
        trace=rules.run_phyclone.output.trace,
    output:
        results_table=report(
            phyc_file_mgr.table_file,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Results table"},
        ),
        newick_file=report(
            phyc_file_mgr.tree_newick_file,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Newick tree"},
        ),
        sample_prevalence_table=report(
            phyc_file_mgr.sample_prev_table,
            category="PhyClone",
            subcategory="Trees",
            labels={"Estimate": "{output_type}", "Type": "Sample prevalence table"},
            ),
    benchmark:
        phyc_file_mgr.prog_benchmarks_dir.joinpath("write_{output_type}_results_phyclone.benchmark.txt")
    log:
        phyc_file_mgr.prog_log_dir.joinpath("write_{output_type}_results_phyclone.log"),
    wildcard_constraints:
        output_type=phyc_file_mgr.consensus_name
    params:
        consensus_threshold=phyc_file_mgr.output_props.get("consensus", {}).get('consensus_threshold', 0.5),
        weight_type=phyc_file_mgr.output_props.get("consensus", {}).get('weight_type', "joint-likelihood"),
    conda:
        "../envs/phyclone.yaml"
    group:
        "PhyClone-Write-Output"
    shell:
        """
        (phyclone consensus -i {input.trace} \
        -o {output.results_table} \
        -t {output.newick_file} \
        -s {output.sample_prevalence_table} \
        --consensus-threshold {params.consensus_threshold} \
        --weight-type {params.weight_type}) >{log} 2>&1
        """


rule plot_phyclone_tree:
    input:
        newick=phyc_file_mgr.tree_newick_file,
        results_table=phyc_file_mgr.table_file,
    output:
        tree_plot=report(
            phyc_file_mgr.phyclone_tree_plot,
            category="PhyClone",
            subcategory="Tree Plots",
            labels={"Estimate": "{output_type}", "Type": "Tree plot"},
            ),
    log:
        phyc_file_mgr.prog_log_dir.joinpath("plot_{output_type}_tree.log"),
    conda:
        "../envs/plot.yaml"
    script:
        """../scripts/plot_phyclone_tree.py"""


# use rule plot_map_tree as plot_consensus_tree with:
#     input:
#         newick=phyc_file_mgr.consensus_newick,
#         results_table=phyc_file_mgr.consensus_table,
#     output:
#         tree_plot=report(
#             phyc_file_mgr.consensus_tree_plot,
#             category="PhyClone",
#             subcategory="Tree Plots",
#             labels={"Estimate": "Consensus", "Type": "Tree plot"},
#             ),
    # log:
    #     phyc_file_mgr.prog_log_dir.joinpath("plot_consensus_tree.log"),


rule get_phyclone_version:
    output:
        file=report(
            phyc_file_mgr.version_file,
            category="PhyClone",
            subcategory="Version",
            labels={"Type": "PhyClone version used to run analysis."},
        ),
    log:
        phyc_file_mgr.prog_log_dir.joinpath("get_phyclone_version.log"),
    conda:
        "../envs/phyclone.yaml"
    group:
        "PhyClone-Run"
    shell:
        "phyclone --version > {output.file} 2> {log}"


if phyc_file_mgr.make_topology_archive:

    rule write_phyclone_topology_archive_and_report:
        input:
            trace=rules.run_phyclone.output.trace,
        output:
            report=report(
                phyc_file_mgr.topology_report,
                category="PhyClone",
                subcategory="Trees",
                labels={"Estimate": "All Unique Topologies", "Type": "Topology Report Table"},
            ),
            archive=phyc_file_mgr.topology_archive,
        benchmark:
            phyc_file_mgr.prog_benchmarks_dir.joinpath("write_phyclone_topology_archive_and_report.benchmark.txt")
        log:
            phyc_file_mgr.prog_log_dir.joinpath("write_phyclone_topology_archive_and_report.log"),
        params:
            top_trees=phyc_file_mgr.get_num_trees_in_topology_archive(),
        conda:
            "../envs/phyclone.yaml"
        group:
            "PhyClone-Write-Output"
        shell:
            """
            (phyclone topology-report -i {input.trace} \
            -o {output.report} \
            -t {output.archive} \
            {params.top_trees}) >{log} 2>&1
            """

else:

    rule write_phyclone_topology_report:
        input:
            trace=rules.run_phyclone.output.trace,
        output:
            report=report(
                phyc_file_mgr.topology_report,
                category="PhyClone",
                subcategory="Trees",
                labels={"Estimate": "All Unique Topologies", "Type": "Topology Report Table"},
            ),
        benchmark:
            phyc_file_mgr.prog_benchmarks_dir.joinpath("write_phyclone_topology_report.benchmark.txt")
        log:
            phyc_file_mgr.prog_log_dir.joinpath("write_phyclone_topology_report.log"),
        conda:
            "../envs/phyclone.yaml"
        group:
            "PhyClone-Write-Output"
        shell:
            """(phyclone topology-report -i {input.trace} -o {output.report}) >{log} 2>&1 """
