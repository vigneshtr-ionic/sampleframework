class DraggableElement extends React.Component {
    constructor(props) {
        super(props);
        this.el = null;
        this.setElRef = element => {
            this.el = element;
        };
    }

    componentDidMount() {
        if (!this.el) return;
        
        let offsetX, offsetY;

        const onMouseDown = (e) => {
            e.preventDefault(); // prevent unwanted text selection
            offsetX = e.clientX - this.el.offsetLeft;
            offsetY = e.clientY - this.el.offsetTop;
            document.addEventListener("mousemove", onMouseMove);
            document.addEventListener("mouseup", onMouseUp);
        };

        const onMouseMove = (e) => {
            const previewArea = document.querySelector(".certificate-preview-container");
            if (!previewArea || !this.el) return;

            const bounds = previewArea.getBoundingClientRect();
            const elBounds = this.el.getBoundingClientRect();
            const originalWidth = elBounds.width; // Store original width
            
            let newLeft = e.clientX - offsetX;
            let newTop = e.clientY - offsetY;

            // Clamp horizontal movement
            if (newLeft < 0) newLeft = 0;
            if (newLeft + originalWidth > bounds.width) {
                newLeft = bounds.width - originalWidth;
            }

            // Clamp vertical movement
            if (newTop < 0) newTop = 0;
            if (newTop + elBounds.height > bounds.height) {
                newTop = bounds.height - elBounds.height;
            }

            this.el.style.left = newLeft + "px";
            this.el.style.top = newTop + "px";
            this.el.style.width = originalWidth + "px"; // Explicitly set width to prevent shrinking
        };

        const onMouseUp = () => {
            document.removeEventListener("mousemove", onMouseMove);
            document.removeEventListener("mouseup", onMouseUp);

            if (this.props.onDragStop && this.el) {
                this.props.onDragStop({
                    left: this.el.offsetLeft,
                    top: this.el.offsetTop
                });
            }
        };

        this.el.addEventListener("mousedown", onMouseDown);
        
        // Store the event handler for cleanup in componentWillUnmount
        this.onMouseDown = onMouseDown;
    }
    
    componentWillUnmount() {
        // Clean up event listeners to prevent memory leaks
        if (this.el && this.onMouseDown) {
            this.el.removeEventListener("mousedown", this.onMouseDown);
        }
    }

    render() {
        return (
            <div
                ref={this.setElRef}
                style={{
                    position: "absolute",
                    cursor: "move",
                    ...this.props.style
                }}
                className={this.props.className}
            >
                {this.props.children}
            </div>
        );
    }
}

export default DraggableElement;