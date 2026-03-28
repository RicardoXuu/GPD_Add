def get_gwas_program(program_id: str) -> dict:
    return {
        "program_id": program_id,
        "status": "pending_implementation",
        "source_reference": "Fig5-derived GWAS result tables",
        "filters": ["trait", "system", "disease_group"],
        "outputs": [
            "trait_table",
            "program_summary",
            "detail_panel_payload",
        ],
    }
