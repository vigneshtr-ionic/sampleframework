const withUniqueId = (WrappedComponent, uniqueId = "") => {
    return class extends React.Component {
        constructor(props) {
            super(props);
        }

        componentDidMount() {
            const dataUniqueId = this.refs.wrappedInstance && typeof this.refs.wrappedInstance.getUniqueId === "function" 
                                    ?  this.refs.wrappedInstance.getUniqueId()
                                    : uniqueId;

            var domNode = ReactDOM.findDOMNode(this.refs.wrappedInstance);
            domNode?.setAttribute("data-dz-unique-id", dataUniqueId);
        }

        triggerSearch(...args) {
            if (this.refs.wrappedInstance && typeof this.refs.wrappedInstance.triggerSearch === 'function') {
                return this.refs.wrappedInstance.triggerSearch(...args);
            }
        }

        render() {
            return (
                <WrappedComponent
                {...this.props}
                ref={this.props.excludeUniqueId ? undefined : "wrappedInstance"}
                />
            );
        }
    };
};
  
export default withUniqueId;