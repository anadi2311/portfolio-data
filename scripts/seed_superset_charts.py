#!/usr/bin/env python3
"""Create lab charts + dashboard on marts.fct_lesson_engagement.

Run inside the Superset container:
  docker exec -i portfolio-superset python3 < scripts/seed_superset_charts.py
Or via scripts/bootstrap-superset.sh (preferred).
"""
from __future__ import annotations

import json

from superset.app import create_app


def main() -> None:
    app = create_app()
    with app.app_context():
        from flask_appbuilder.security.sqla.models import User
        from superset import db
        from superset.connectors.sqla.models import SqlaTable
        from superset.models.dashboard import Dashboard
        from superset.models.slice import Slice

        ds = (
            db.session.query(SqlaTable)
            .filter_by(table_name="fct_lesson_engagement")
            .one()
        )
        admin = db.session.query(User).filter_by(username="admin").one()

        def metric(column: str, aggregate: str, col_type: str) -> dict:
            return {
                "expressionType": "SIMPLE",
                "column": {"column_name": column, "type": col_type},
                "aggregate": aggregate,
                "label": f"{aggregate}({column})",
                "optionName": f"metric_{column}",
            }

        def ensure_chart(
            name: str,
            description: str,
            metrics: list[dict],
            show_legend: bool = False,
        ) -> Slice:
            existing = db.session.query(Slice).filter_by(slice_name=name).first()
            if existing:
                return existing
            params = {
                "viz_type": "dist_bar",
                "datasource": f"{ds.id}__table",
                "groupby": ["lesson_slug"],
                "metrics": metrics,
                "adhoc_filters": [],
                "row_limit": 100,
                "color_scheme": "supersetColors",
                "show_legend": show_legend,
                "order_desc": True,
                "contribution": False,
            }
            if len(metrics) == 1 and metrics[0]["column"]["column_name"] == "finish_rate":
                params["y_axis_format"] = ",.2f"
            query_context = {
                "datasource": {"id": ds.id, "type": "table"},
                "force": False,
                "queries": [
                    {
                        "columns": ["lesson_slug"],
                        "metrics": metrics,
                        "filters": [],
                        "row_limit": 100,
                    }
                ],
                "result_format": "json",
                "result_type": "full",
            }
            chart = Slice(
                slice_name=name,
                description=description,
                viz_type="dist_bar",
                datasource_type="table",
                datasource_id=ds.id,
                params=json.dumps(params),
                query_context=json.dumps(query_context),
                owners=[admin],
                created_by=admin,
                changed_by=admin,
            )
            db.session.add(chart)
            db.session.flush()
            return chart

        chart1 = ensure_chart(
            "Finish rate by lesson",
            "Author scoreboard from marts.fct_lesson_engagement (dbt-reviewed finish_rate).",
            [metric("finish_rate", "AVG", "FLOAT")],
        )
        chart2 = ensure_chart(
            "Starts vs finishes by lesson",
            "Compare starts and finishes per lesson from the dbt mart.",
            [
                metric("starts", "SUM", "BIGINT"),
                metric("finishes", "SUM", "BIGINT"),
            ],
            show_legend=True,
        )

        dash = db.session.query(Dashboard).filter_by(slug="author-lesson-engagement").first()
        if not dash:
            dash = (
                db.session.query(Dashboard)
                .filter_by(dashboard_title="Author lesson engagement")
                .first()
            )

        def chart_meta(chart: Slice, chart_key: str, row_key: str) -> dict:
            return {
                "type": "CHART",
                "id": chart_key,
                "children": [],
                "parents": ["ROOT_ID", "GRID_ID", row_key],
                "meta": {
                    "chartId": chart.id,
                    "width": 12,
                    "height": 50,
                    "sliceName": chart.slice_name,
                    "uuid": str(getattr(chart, "uuid", "") or ""),
                },
            }

        position = {
            "DASHBOARD_VERSION_KEY": "v2",
            "ROOT_ID": {"type": "ROOT", "id": "ROOT_ID", "children": ["GRID_ID"]},
            "GRID_ID": {
                "type": "GRID",
                "id": "GRID_ID",
                "children": ["ROW-1", "ROW-2"],
                "parents": ["ROOT_ID"],
            },
            "ROW-1": {
                "type": "ROW",
                "id": "ROW-1",
                "children": ["CHART-1"],
                "parents": ["ROOT_ID", "GRID_ID"],
                "meta": {"background": "BACKGROUND_TRANSPARENT"},
            },
            "ROW-2": {
                "type": "ROW",
                "id": "ROW-2",
                "children": ["CHART-2"],
                "parents": ["ROOT_ID", "GRID_ID"],
                "meta": {"background": "BACKGROUND_TRANSPARENT"},
            },
            "CHART-1": chart_meta(chart1, "CHART-1", "ROW-1"),
            "CHART-2": chart_meta(chart2, "CHART-2", "ROW-2"),
        }

        if dash:
            dash.slices = [chart1, chart2]
            dash.position_json = json.dumps(position)
            dash.published = True
            dash.slug = dash.slug or "author-lesson-engagement"
        else:
            dash = Dashboard(
                dashboard_title="Author lesson engagement",
                slug="author-lesson-engagement",
                published=True,
                position_json=json.dumps(position),
                json_metadata=json.dumps({"chart_configuration": {}}),
                owners=[admin],
                created_by=admin,
                changed_by=admin,
            )
            dash.slices = [chart1, chart2]
            db.session.add(dash)

        db.session.commit()
        print(
            f"OK charts={chart1.id},{chart2.id} dashboard={dash.id} "
            f"url=/superset/dashboard/author-lesson-engagement/"
        )


if __name__ == "__main__":
    main()
