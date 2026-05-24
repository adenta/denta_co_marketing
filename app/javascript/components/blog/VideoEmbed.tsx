type VideoEmbedProps = {
  url: string;
};

export default function VideoEmbed({ url }: VideoEmbedProps) {
  return (
    <div className="blog-video-embed not-prose">
      <div className="blog-video-embed__frame">
        <video
          className="blog-video-embed__media"
          controls
          playsInline
          preload="metadata"
          src={url}
        />
      </div>
    </div>
  );
}
