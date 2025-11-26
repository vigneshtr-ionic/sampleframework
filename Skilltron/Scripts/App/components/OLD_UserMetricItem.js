window.UserMetricItem = React.createClass({
    render: function () {
        return (
            <div className="user-metric row" key={this.props.keyValue}>
                <div className="col-md-4 col-lg-6 metric-image">
                    <div className={"metric-icon " + this.props.metricIconCls}></div>
                </div>
                <div className="col-md-8 col-lg-6 text-center metric-item">
                    <div className="metric-count">{this.props.value}</div>
                    <div className="metric-text text-uppercase">{this.props.name}</div>
                </div>
            </div>
        );
    }
});
