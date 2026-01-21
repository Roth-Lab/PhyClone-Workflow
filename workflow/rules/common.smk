from pathlib import Path


class ConfigManager(object):

    def __init__(self, config):
        self.config = config
        self.out_dir = Path(config["out_directory"])
        self.log_dir = self.out_dir.joinpath("logs")
        self.benchmarks_dir = self.out_dir.joinpath("benchmarks")
        self.out_dir = self.out_dir.joinpath("pipeline_outputs")
        self.input_dir = self.out_dir.joinpath("input")
        self.snakefile_logdir = self.log_dir.joinpath("main_snakefile_logs")
        self.prev_clustering = config.get("previous_clustering", None)

    def get_program_config(self, prog):
        return self.config.get(prog, {})

    def get_prog_out_dir(self, prog):
        return self.out_dir.joinpath(prog)

    @property
    def use_previous_clustering(self):
        return self.prev_clustering is not None


class ProgFileManager(object):

    def __init__(self, config_mgr, prog_name):
        self.cfg_mgr = config_mgr
        self.prog_config = config_mgr.get_program_config(prog_name)
        self.run_dir = Path(config_mgr.get_prog_out_dir(prog_name))
        self.prog_log_dir = self.get_prog_log_dir(prog_name)
        self.version_file = self.run_dir.joinpath("{}.version.txt".format(prog_name))
        self.prog_benchmarks_dir = self.cfg_mgr.benchmarks_dir.joinpath(prog_name)

    def get_output_file_path(self, file_name):
        return self.run_dir.joinpath(file_name)

    def get_prog_log_dir(self, prog_name):
        return self.cfg_mgr.log_dir.joinpath("{}_logs".format(prog_name))

    def get_seed(self):
        seed = self.prog_config.get("seed", None)
        if seed:
            return "--seed {}".format(seed)
        else:
            return ""


class PhyCloneFileManager(ProgFileManager):

    def __init__(self, config_mgr, prog_name):
        super().__init__(config_mgr, prog_name)

        self.trace_file = self.get_output_file_path("trace.h5")
        self.map_name = "MAP"
        self.consensus_name = "Consensus"
        self.make_topology_report = False
        self.make_topology_archive = False

        self.phyclone_output_types = self._get_phyclone_output_types()

        topology_report_folder = "Topology_Report"

        self.topology_report = self.get_phyclone_result_filepath(
            topology_report_folder,
            "topology_report.tsv.gz",
        )
        self.topology_archive = self.get_phyclone_result_filepath(
            topology_report_folder,
            "sampled_topologies.tar.gz",
        )

        self.tree_newick_file = self.get_phyclone_result_filepath(
            "{output_type}",
            "{output_type}_tree.nwk",
        )
        self.table_file = self.get_phyclone_result_filepath(
            "{output_type}",
            "{output_type}_results_table.tsv.gz",
        )
        self.sample_prev_table = self.get_phyclone_result_filepath(
            "{output_type}",
            "{output_type}_sample_prevalence_table.tsv.gz",
        )
        self.phyclone_tree_plot = self.get_phyclone_result_filepath(
            "{output_type}",
            "{output_type}_tree.svg",
        )

        self.run_stats_file = self.get_output_file_path("run_stats.txt")

        self.phyclone_stats_file = self.get_output_file_path("stats.tsv")

        self.output_props = self.prog_config.get("output_options", {})

        self.map_opts = self.output_props.get("map", {})
        self.consensus_opts = self.output_props.get("consensus", {})
        self.topology_report_opts = self.output_props.get("topology_report", {})

    def get_phyclone_out_file_list(self):
        return [self.tree_newick_file, self.table_file, self.sample_prev_table, self.phyclone_tree_plot]

    def get_phyclone_result_filepath(self, output_type, file_name):
        return self.run_dir.joinpath(output_type, file_name)

    def get_num_trees_in_topology_archive(self):
        top_trees = self.topology_report_opts.get("number_of_top_trees", "all")
        if top_trees == "all":
            return ""
        else:
            return "--top-trees {}".format(top_trees)

    def get_outlier_options(self):
        if not self.prog_config.get("enable_outlier_modelling", True):
            return "-l {}".format(0.0)
        else:
            outlier_modelling_options = self.prog_config.get("outlier_modelling_options", {})
            outlier_opts = "-l {}".format(outlier_modelling_options.get("outlier_prob", 0.0001))
            if outlier_modelling_options.get("assign_loss_prob", True):
                outlier_opts += " --assign-loss-prob"
                outlier_opts += " --high-loss-prob {}".format(outlier_modelling_options.get("high_loss_prob", 0.4))
            return outlier_opts

    def get_time(self):
        time_val = self.prog_config["max_time"]
        if time_val:
            return "--max-time {}".format(time_val)
        else:
            return ""

    def get_concentration_update(self):
        should_update = self.prog_config["concentration_update"]
        if should_update:
            return ""
        else:
            return "--no-concentration-update"


    def _get_phyclone_output_types(self):
        output_props = self.prog_config.get("output_options", {})

        output_types = []

        for output_type, options in output_props.items():
            if output_type == "map":
                if options["make_map_tree"]:
                    output_types.append(self.map_name)
            elif output_type == "consensus":
                if options["make_consensus_tree"]:
                    output_types.append(self.consensus_name)
            elif output_type == "topology_report":
                if options["make_topology_report"]:
                    self.make_topology_report = True
                if options["make_topology_archive"]:
                    self.make_topology_archive = True
            else:
                raise NotImplemented("Tree output type {} is invalid.".format(output_type))

        return output_types


class PyCloneFileManager(ProgFileManager):

    def __init__(self, config_mgr, prog_name):
        super().__init__(config_mgr, prog_name)
        self.trace_file = self.get_output_file_path("trace.h5")
        self.stats_file = self.get_output_file_path("stats.txt")
        self.clusters_file = self.get_output_file_path("clusters.tsv.gz")
