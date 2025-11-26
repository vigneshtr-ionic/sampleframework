window.KRAPanel = React.createClass({
    render: function () {

        var kraPanelHtml;
        if (this.props.kras._fetching === true) {
            kraPanelHtml = <div className="text-center center-message">Loading KRAs...</div>;
        } else if (this.props.kras && this.props.kras.length > 0) {
            var rows = [];
            this.props.kras.forEach(function (kraRow, i) {
                rows.push(<KRARow key={i + 1} sno={kraRow.sno} kra={kraRow.kra} kraDetail={kraRow.kraDetail}/>);
            });
            kraPanelHtml = (
                <div className="col-md-4 hidden-xs hidden-sm">
                    <div className="KRAPanelContainer">
                        <div className="panel-header">Your KRAs for Jul 2015 - Jun 2016</div>
                        <table className="KRATable">
                            <colgroup>
                                <col className="sno"/>
                                <col className="kra"/>
                                <col className="kraDetail"/>
                            </colgroup>
                            <thead>
                            <tr>
                                <th></th>
                                <th>Key Result Area</th>
                                <th>Target for the year</th>
                            </tr>
                            </thead>
                            <tbody>{rows}</tbody>
                        </table>
                    </div>
                </div>
            );
        } else {
            kraPanelHtml = <div className="text-center center-message">No KRAs specified!</div>;
        }

        return kraPanelHtml;
    }
});
