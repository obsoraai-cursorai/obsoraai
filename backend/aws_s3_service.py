"""
AWS S3 Service for Obscuro Video Storage
Handles video file uploads, downloads, and management
"""

import boto3
import os
import uuid
from typing import Optional, Dict, Any
from botocore.exceptions import ClientError
import logging

logger = logging.getLogger(__name__)

class S3Service:
    def __init__(self):
        self.aws_access_key_id = os.getenv('AWS_ACCESS_KEY_ID')
        self.aws_secret_access_key = os.getenv('AWS_SECRET_ACCESS_KEY')
        self.aws_region = os.getenv('AWS_REGION', 'us-east-1')
        self.bucket_name = os.getenv('AWS_S3_BUCKET', 'obsora-video-storage')
        
        # Initialize S3 client
        self.s3_client = boto3.client(
            's3',
            aws_access_key_id=self.aws_access_key_id,
            aws_secret_access_key=self.aws_secret_access_key,
            region_name=self.aws_region
        )
        
        # CDN URL for public access
        self.cdn_url = os.getenv('EXPO_PUBLIC_CDN_URL', f'https://{self.bucket_name}.s3.{self.aws_region}.amazonaws.com')
    
    def upload_video(self, file_path: str, user_id: str, video_id: str) -> Dict[str, Any]:
        """
        Upload video file to S3
        
        Args:
            file_path: Local path to video file
            user_id: User ID for organization
            video_id: Unique video identifier
            
        Returns:
            Dict with upload result including S3 key and public URL
        """
        try:
            # Generate S3 key with user organization
            file_extension = os.path.splitext(file_path)[1]
            s3_key = f"videos/{user_id}/{video_id}{file_extension}"
            
            # Upload file to S3
            self.s3_client.upload_file(
                file_path,
                self.bucket_name,
                s3_key,
                ExtraArgs={
                    'ContentType': 'video/mp4',
                    'ACL': 'public-read'  # Make publicly accessible
                }
            )
            
            # Generate public URL
            public_url = f"{self.cdn_url}/{s3_key}"
            
            logger.info(f"Video uploaded successfully: {s3_key}")
            
            return {
                'success': True,
                's3_key': s3_key,
                'public_url': public_url,
                'bucket': self.bucket_name,
                'region': self.aws_region
            }
            
        except ClientError as e:
            logger.error(f"S3 upload failed: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
        except Exception as e:
            logger.error(f"Unexpected error during S3 upload: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
    
    def upload_frame(self, frame_path: str, user_id: str, video_id: str, frame_index: int) -> Dict[str, Any]:
        """
        Upload extracted frame to S3
        
        Args:
            frame_path: Local path to frame image
            user_id: User ID for organization
            video_id: Video identifier
            frame_index: Frame number in sequence
            
        Returns:
            Dict with upload result
        """
        try:
            # Generate S3 key for frame
            s3_key = f"frames/{user_id}/{video_id}/frame_{frame_index:03d}.jpg"
            
            # Upload frame to S3
            self.s3_client.upload_file(
                frame_path,
                self.bucket_name,
                s3_key,
                ExtraArgs={
                    'ContentType': 'image/jpeg',
                    'ACL': 'public-read'
                }
            )
            
            # Generate public URL
            public_url = f"{self.cdn_url}/{s3_key}"
            
            logger.info(f"Frame uploaded successfully: {s3_key}")
            
            return {
                'success': True,
                's3_key': s3_key,
                'public_url': public_url,
                'frame_index': frame_index
            }
            
        except ClientError as e:
            logger.error(f"S3 frame upload failed: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
        except Exception as e:
            logger.error(f"Unexpected error during S3 frame upload: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
    
    def delete_video(self, s3_key: str) -> Dict[str, Any]:
        """
        Delete video and related files from S3
        
        Args:
            s3_key: S3 key of the video to delete
            
        Returns:
            Dict with deletion result
        """
        try:
            # Delete video file
            self.s3_client.delete_object(
                Bucket=self.bucket_name,
                Key=s3_key
            )
            
            # Delete related frames (assuming frames are in frames/{user_id}/{video_id}/)
            if s3_key.startswith('videos/'):
                # Extract user_id and video_id from s3_key
                parts = s3_key.split('/')
                if len(parts) >= 3:
                    user_id = parts[1]
                    video_id = parts[2].split('.')[0]  # Remove file extension
                    
                    # List and delete frames
                    frames_prefix = f"frames/{user_id}/{video_id}/"
                    response = self.s3_client.list_objects_v2(
                        Bucket=self.bucket_name,
                        Prefix=frames_prefix
                    )
                    
                    if 'Contents' in response:
                        for obj in response['Contents']:
                            self.s3_client.delete_object(
                                Bucket=self.bucket_name,
                                Key=obj['Key']
                            )
            
            logger.info(f"Video and frames deleted successfully: {s3_key}")
            
            return {
                'success': True,
                'message': 'Video and related files deleted successfully'
            }
            
        except ClientError as e:
            logger.error(f"S3 deletion failed: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
        except Exception as e:
            logger.error(f"Unexpected error during S3 deletion: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
    
    def get_presigned_url(self, s3_key: str, expiration: int = 3600) -> Dict[str, Any]:
        """
        Generate presigned URL for private file access
        
        Args:
            s3_key: S3 key of the file
            expiration: URL expiration time in seconds
            
        Returns:
            Dict with presigned URL
        """
        try:
            presigned_url = self.s3_client.generate_presigned_url(
                'get_object',
                Params={'Bucket': self.bucket_name, 'Key': s3_key},
                ExpiresIn=expiration
            )
            
            return {
                'success': True,
                'presigned_url': presigned_url,
                'expires_in': expiration
            }
            
        except ClientError as e:
            logger.error(f"Presigned URL generation failed: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
        except Exception as e:
            logger.error(f"Unexpected error during presigned URL generation: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
    
    def list_user_videos(self, user_id: str) -> Dict[str, Any]:
        """
        List all videos for a specific user
        
        Args:
            user_id: User ID to list videos for
            
        Returns:
            Dict with list of videos
        """
        try:
            prefix = f"videos/{user_id}/"
            response = self.s3_client.list_objects_v2(
                Bucket=self.bucket_name,
                Prefix=prefix
            )
            
            videos = []
            if 'Contents' in response:
                for obj in response['Contents']:
                    video_info = {
                        's3_key': obj['Key'],
                        'public_url': f"{self.cdn_url}/{obj['Key']}",
                        'size': obj['Size'],
                        'last_modified': obj['LastModified'].isoformat(),
                        'video_id': obj['Key'].split('/')[-1].split('.')[0]
                    }
                    videos.append(video_info)
            
            return {
                'success': True,
                'videos': videos,
                'count': len(videos)
            }
            
        except ClientError as e:
            logger.error(f"S3 list videos failed: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }
        except Exception as e:
            logger.error(f"Unexpected error during S3 list videos: {str(e)}")
            return {
                'success': False,
                'error': str(e)
            }

# Global S3 service instance
s3_service = S3Service()
