window.KRARow = React.createClass({
    render: function () {
        return (
            <tr>
                <td>
                    <div className="snoBubble">{this.props.sno}</div>

                </td>
                <td>{this.props.kra}</td>
                <td>{this.props.kraDetail}</td>
            </tr>
        );

    }
});
